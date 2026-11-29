package AOC::Image::Stamp;

use strict;
use warnings;

require Exporter;

use AOC::Image::Canvas;

our @ISA = qw(Exporter);
our %EXPORT_TAGS = (
	'all' => [qw(
		stamp_box
		stamp_cross
		stamp_square
	)],
);
our @EXPORT_OK = (@{$EXPORT_TAGS{'all'}});

# this is a library of stamps
# there is a default stamp size of 10x10 pixels

sub background {
	my ($transparent) = @_;

	my $canvas = AOC::Image::Canvas->new(10, 10, 255);
	if ($transparent // 0) {
		$canvas->defaultTransparency()->makeTransparent();
	}

	return $canvas;
}

sub horizontal {
	my ($canvas, $start, $end, $y, $pixel) = @_;

	for my $x ($start .. $end) {
		$canvas->setPixel($x, $y, @$pixel);
	}

	return $canvas;
}

sub vertical {
	my ($canvas, $start, $end, $x, $pixel) = @_;

	for my $y ($start .. $end) {
		$canvas->setPixel($x, $y, @$pixel);
	}

	return $canvas;
}

sub stamp_cross {
	my ($transparent) = @_;

	my $canvas = background($transparent);

	#..........
	#....11....
	#....11....
	#....11....
	#.11111111.
	#.11111111.
	#....11....
	#....11....
	#....11....
	#..........

	my @white = (255, 255, 255);
	horizontal($canvas, 1, 8, 4, \@white);
	horizontal($canvas, 1, 8, 5, \@white);
	vertical($canvas, 1, 8, 4, \@white);
	vertical($canvas, 1, 8, 5, \@white);

	return $canvas;
}

sub stamp_box {
	my ($transparent) = @_;

	my $canvas = background($transparent);

	#..........
	#.11111111.
	#.1......1.
	#.1......1.
	#.1......1.
	#.1......1.
	#.1......1.
	#.1......1.
	#.11111111.
	#..........

	my @white = (255, 255, 255);
	horizontal($canvas, 1, 8, 1, \@white);
	horizontal($canvas, 1, 8, 8, \@white);
	vertical($canvas, 1, 8, 1, \@white);
	vertical($canvas, 1, 8, 8, \@white);

	return $canvas;
}

sub stamp_square {
	my ($transparent) = @_;

	my $canvas = background($transparent);

	my @white = (255, 255, 255);
	for my $y (1 .. 8) {
		horizontal($canvas, 1, 8, $y, \@white);
	}

	return $canvas;
}

1;
