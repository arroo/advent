package AOC::Image::Canvas;

use strict;
use warnings;

sub new {
	my $class = shift;
	my ($width, $height, $maxColour) = @_;

	die "bad max colour value: $maxColour\n" unless (0 < $maxColour and $maxColour < 65536);

	my $self = bless {
		'H' => $height,
		'W' => $width,
		'MC' => $maxColour,
		'packTempl' => $maxColour < 256 ? 'C' : 'S>',
		'subPixelBytes' => $maxColour < 256 ? 1 : 2,
		'pixelMask' => $maxColour < 256 ? 255 : 65535,
		'canvas' => '',
		'mustInside' => 1,
		'transparency' => undef,
	}, $class;

	# set last pixel to black in order to allocate whole buffer
	$self->black($width-1, $height-1);

	return $self;
}

sub setTransparency {
	my ($self, $r, $g, $b) = @_;

	$self->{'transparency'} = pack($self->{'packTempl'} . '3', $r, $g, $b);

	return $self;
}

sub defaultTransparency {
	my ($self) = @_;

	return $self->setTransparency(255, 0, 220); # pink
	# return $self->setTransparency(1, 0, 1); # near-black
}

sub makeTransparent {
	my ($self) = @_;

	for my $y (0 .. $self->{'H'}-1) {
		for my $x (0 .. $self->{'W'}-1) {
			$self->setPixelTransparent($x, $y);
		}
	}

	return $self;
}

sub invert {
	my ($self, $allowTransparentInversion) = @_;

	$allowTransparentInversion //= 0;

	for my $y (0 .. $self->{'H'}-1) {
		for my $x (0 .. $self->{'W'}-1) {
			my $pixel = $self->getPixel($x, $y);
			next unless (defined $pixel);

			my @inverted = map { $self->{'MC'} - $_ } @$pixel;

			# check if inversion causes transparency
			if (defined $self->{'transparency'}
				and $self->{'transparency'} eq pack($self->{'packTempl'} . '3', @inverted)
				and not $allowTransparentInversion) {

				die "inversion causes unintended transparency at ($x, $y)\n";
			}

			$self->setPixel($x, $y, @inverted);
		}
	}

	return $self;
}

sub canOutside {
	my ($self, $new) = @_;

	my $old = $self->{'mustInside'} ? 1 : 0;

	$self->{'mustInside'} = $new ? 0 : 1;

	return $old;
}

sub ppmHeader {
	my ($self) = @_;

	my $header = "P6 $self->{'W'} $self->{'H'} $self->{'MC'}\n";

	return $header;
}

sub setPixel {
	my ($self, $x, $y, $r, $g, $b) = @_;


	unless (0 <= $x and $x < $self->{'W'} and 0 <= $y and $y < $self->{'H'}) {
		die "set out of bounds ($x, $y)\n" if ($self->{'mustInside'});

		return $self;
	}

	my $bits = 8 * $self->{'subPixelBytes'};
	my $mask = $self->{'pixelMask'};

	my $loc = ($y * $self->{'W'} + $x) * 3;
	vec($self->{'canvas'}, $loc++, $bits) = $r & $mask;
	vec($self->{'canvas'}, $loc++, $bits) = $g & $mask;
	vec($self->{'canvas'}, $loc, $bits) = $b & $mask;

	return $self;
}

sub setPixelTransparent {
	my ($self, $x, $y) = @_;

	die "canvas has no transparency defined\n" unless (defined $self->{'transparency'});

	return $self->setPixel($x, $y, unpack($self->{'packTempl'} . '3', $self->{'transparency'}));
}

sub black {
	my ($self, $x, $y) = @_;

	return $self->setPixel($x, $y, 0, 0, 0);
}

sub white {
	my ($self, $x, $y) = @_;

	my $max = $self->{'MC'};

	return $self->setPixel($x, $y, $max, $max, $max);
}

sub getPixel {
	my ($self, $x, $y) = @_;

	unless (0 <= $x and $x < $self->{'W'} and 0 <= $y and $y < $self->{'H'}) {
		die "get out of bounds ($x, $y)\n" if ($self->{'mustInside'});

		return undef;
	}

	my $bits = 8 * $self->{'subPixelBytes'};
	my $loc = ($y * $self->{'W'} + $x) * 3;

	my $r = vec($self->{'canvas'}, $loc++, $bits);
	my $g = vec($self->{'canvas'}, $loc++, $bits);
	my $b = vec($self->{'canvas'}, $loc, $bits);

	if (defined $self->{'transparency'}
	and pack($self->{'packTempl'} . '3', $r, $g, $b) eq $self->{'transparency'}) {

		return undef;
	}

	my @pixel = ($r, $g, $b);

	return wantarray ? @pixel : \@pixel;
}

sub scale {
	my ($self, $sizeX, $sizeY) = @_;

	$sizeY //= $sizeX;

	die "cannot scale down\n" unless ($sizeX > 0 and $sizeY > 0);

	my $canvas = AOC::Image::Canvas->new($self->{'W'} * $sizeX, $self->{'H'} * $sizeY, $self->{'MC'});
	if (defined $self->{'transparency'}) {
		$canvas->{'transparency'} = $self->{'transparency'}; # can copy directly
	}

	for my $baseY (0 .. $self->{'H'}-1) {
		for my $baseX (0 .. $self->{'W'}-1) {
			my $pixel = $self->getPixel($baseX, $baseY);

			my $X = $baseX * $sizeX;
			my $Y = $baseY * $sizeY;

			for my $y (0 .. $sizeY-1) {
				for my $x (0 .. $sizeX-1) {
					if (defined $pixel) {
						$canvas->setPixel($X + $x, $Y + $y, @$pixel);
					} else {
						$canvas->setPixelTransparent($X + $x, $Y + $y);
					}
				}
			}
		}
	}

	return $canvas;
}

# paste a canvas on top of an existing canvas
sub stamp {
	my ($self, $baseX, $baseY, $src) = @_;

	my $mustInsideDst = $self->canOutside(1);
	my $mustInsideSrc = $src->canOutside(1);

	for my $y (0 .. $src->{'H'}-1) {
		for my $x (0 .. $src->{'W'}-1) {
			my $pixel = $src->getPixel($x, $y);
			next unless defined $pixel;

			$self->setPixel($baseX + $x, $baseY + $y, @$pixel);
		}
	}

	$self->canOutside($mustInsideDst);
	$src->canOutside($mustInsideSrc);

	return $self;
}

# paste an image on top of an existing canvas
sub paste {
	my ($self, $baseX, $baseY, $matrix) = @_;

	for my $y (0 .. $#$matrix) {
		my $row = $matrix->[$y];
		for my $x (0 .. $#$row) {
			my $pixel = $row->[$x];
			next unless (defined $pixel);

			if (0) {
				my $offX = $baseX + $x;
				my $offY = $baseY + $y;
				print "setPixel($offX, $offY, " . join(', ', @$pixel) . ")\n";
			}

			$self->setPixel($baseX + $x, $baseY + $y, @$pixel);
		}
	}

	return $self;
}

sub generatePPM {
	my ($self) = @_;

	my $ppm = $self->ppmHeader();

	#my ($size, $packMax, $bits) = $self->packSize();

	return $ppm . $self->{'canvas'};
}

sub streamPPM {
	my ($self, $fh) = @_;

	print $fh $self->ppmHeader();

	for my $y (0 .. $self->{'H'}-1) {
		for my $x (0 .. $self->{'W'}-1) {
			print $fh $self->getPixel($x, $y);
		}
	}
}

sub writePPM {
	my ($self, $filename) = @_;

	$filename //= 'image.ppm';

	open (my $fh, '>:raw', $filename) or die "cannot open $filename: $!\n";
	$self->streamPPM($fh);
	close($fh);
}
1;
