package AOC::Image;

use strict;
use warnings;

require Exporter;

use Data::Dumper;

our @ISA = qw(Exporter);
our %EXPORT_TAGS = (
	'all' => [qw(
		pixel
		pRed
		pGreen
		pBlue
		whitePixel
		whitePixelF
		blackPixel
		blackPixelF
		generateBWImage
		generateImage
	)],
);
our @EXPORT_OK = (@{$EXPORT_TAGS{'all'}});

sub pixel {
	my ($red, $green, $blue) = @_;

	my $pixel = '';
	vec($pixel, 0, 16) = $red & 65535;
	vec($pixel, 16, 16) = $green & 65535;
	vec($pixel, 32, 16) = $blue & 65535;

	#return [$red, $green, $blue];
	return $pixel
}

#sub pRed { return $_[0][0] }
sub pRed { return vec($_[0], 0, 16) }
sub pGreen { return vec($_[0], 16, 16) }
sub pBlue { return vec($_[0], 32, 16) }

#sub pGreen { return $_[0][1] }

#sub pBlue { return $_[0][2] }

sub whitePixel {
	my ($max) = @_;

	return pixel($max, $max, $max);
}

sub whitePixelF {
	my ($max) = @_;

	return sub {
		return whitePixel($max);
	};
}

sub blackPixel {
	return pixel(0, 0, 0);
}

sub blackPixelF {
	return sub { return blackPixel() };
}

# generate an image in PPM format from 2D array $arr of size $squareSize
sub generateBWImage {
	my ($arr, $squareSize) = @_;

	my ($width, $height) = (0, 0);
	my $maxColour = 255;
	my @img;

	for my $row (@$arr) {
		$height++;
		my $curWidth = scalar @$row;
		$width = $curWidth > $width ? $curWidth : $width; # TODO: allow non-square images with buffering

		for (1 .. $squareSize) {
			for my $x (@$row) {
				my $p = $x ? whitePixel($maxColour) : blackPixel();
				for (1 .. $squareSize) {
					push @img, $p;
				}
			}
		}
	}

	return generateImage($width*$squareSize, $height*$squareSize, $maxColour, \@img);
}

sub ppmHeader {
	my ($width, $height, $maxColour) = @_;

	die "bad max colour value: $maxColour\n" unless (0 < $maxColour and $maxColour < 65536);

	my $size = $maxColour < 256 ? 'C': 'S>';

	my $header = "P6 $width $height $maxColour\n";

	return ($header, $size);
}

sub generateImage {
	my ($width, $height, $maxColour, $img) = @_;

	my ($ppm, $size) = ppmHeader($width, $height, $maxColour);

	for my $pixel (@$img) {
		$ppm .= pack($size.'3', pRed($pixel), pGreen($pixel), pBlue($pixel));
	}


	return $ppm;
}

sub generateImage2 {
	my ($width, $height, $maxColour, $img) = @_;

	my $ppm = ppmHeader($width, $height, $maxColour);

	return $ppm;
}



1;
