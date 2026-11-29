#!/usr/bin/env perl

use warnings;
use strict;

use AOC::Image qw(:all);
use AOC::Image::Canvas;
use AOC::Image::Stamp qw(:all);

use Data::Dumper;
$Data::Dumper::Sortkeys = 1;

sub checkerboard {
	my ($width, $height, $arr, $squareSize) = @_;

	$squareSize //= 1;

	my $canvas = AOC::Image::Canvas->new($width*$squareSize, $height*$squareSize, 255);

	my $Y = 0;
	for my $row (@$arr) {
		for (1 .. $squareSize) {
			my $X=0;
			for my $cell (@$row) {
				for (1 .. $squareSize) {
					if ($cell) {
						$canvas->white($X, $Y);
						#$canvas->setPixel($X, $Y, 0, 0, 255);

					} else {
						#$canvas->black($X, $Y);
					}

					$X++;
				}
			}
			$Y++;
		}
	}

	#print unpack("b*", $canvas->{'canvas'});
	#print "\n";

	return $canvas;
}

sub circle {
	my ($radius) = @_;

	my @matrix;
	my $radSquare = $radius * $radius;

	for my $y (-$radius .. $radius) {
		my $yS = $y * $y;
		my @row;
		for my $x (-$radius .. $radius) {
			if ($x * $x + $yS <= $radSquare) {
				push @row, 1;
			} else {
				push @row, undef;
			}
		}

		push @matrix, \@row;
	}

	return \@matrix;
}

sub cross {
	my ($size) = @_;

	$size //= 10;

	my $canvas = AOC::Image::Canvas->new($size*2+1, $size*2+1, 255);
	$canvas->defaultTransparency()->makeTransparent();

	for my $i (0 .. $size*2) {
		$canvas->setPixel($size, $i, 0, 255, 0);
		$canvas->setPixel($i, $size, 0, 255, 0);
	}

	return $canvas;
}

sub main2 {
	my ($width, $height) = (64, 48);
	#($width, $height) = (2, 2);

	my @arr;

	my $i = 0;
	for my $y (1 .. $height) {
		my @row;
		for my $x (1 .. $width) {
			push @row, ++$i % 2;
		}
		$i++;

		push @arr, \@row;
	}

	if (0) {
		for my $row (@arr) {
			for my $x (@$row) {
				print $x ? "X" : " ";
			}

			print "\n";
		}
	}

	my $canvas = checkerboard($width, $height, \@arr);
	#my $img = generateBWImage(\@arr, 10);

	$canvas = $canvas->scale(10);

	if (0) {
		my $small = checkerboard($width, $height, \@arr, 1)->scale(10);
		my $big = checkerboard($width, $height, \@arr, 10);

		if ($small->{'canvas'} ne $big->{'canvas'}) {
			die "different";
		}
	}

	muckAbout($canvas);

	open (my $fh, '>:raw', 'image.ppm') or die "cannot open: $!\n";
	my $img = $canvas->generatePPM();
	print $fh $img;
	close($fh);
}

sub muckAbout {
	my ($canvas, $t) = @_;

	if (0) {
		for my $x (300 .. 339) {
			for my $y (200 .. 280) {
				$canvas->setPixel($x, $y, 255, 0, 0);
			}
		}
	}

	# add a red rectangle to the middle of the canvas
	if (1) {
		my @red = (255, 0, 0);
		my @matrix;
		for my $y (1 .. 80) {
			my @row;
			for my $x (1 .. 40) {
				push @row, \@red;
			}
			push @matrix, \@row;
		}
		$canvas->paste(300, 200, \@matrix);
		$canvas->paste(20, 20, \@matrix);
		$canvas->paste(500, 300, \@matrix);
	}

	if (1) {
		my $circle = circle(20);
		my @blue = (0, 0, 255);

		#print Dumper($circle);
		for my $row (@$circle) {
			#print join('', map { defined $_ ? '.' : ' '} @$row) . "\n";
		}

		my @matrix;
		for my $y (0 .. $#$circle) {
			my @row;
			my $row = $circle->[$y];

			for my $x (0 .. $#$row) {
				if (defined $row->[$x]) {
					push @row, \@blue;
				} else {
					push @row, undef;
				}
			}

			push @matrix, \@row;
		}

		$canvas->paste(20, 300, \@matrix);
	}

	if (0) {
		# make transparent rectangle in middle of canvas
		$canvas->defaultTransparency();
		my $baseX = 520;
		my $baseY = 20;

		for my $y (1 .. 40) {
			for my $x (1 .. 80) {
				$canvas->setPixelTransparent($baseX + $x-1, $baseY + $y-1);
			}
		}
	}

	if (1) {
		$canvas->stamp(-65, -50, cross()->scale(10));
	}

	if (1) {
		#$canvas->defaultTransparency()->makeTransparent();
		$canvas->stamp(315, 235, stamp_cross(1));
		$canvas->stamp(315, 225, stamp_box(1));
		$canvas->stamp(315, 245, stamp_square(1));
	}

	if (0) {
		#$canvas->setTransparency(1, 1, 1);
		#$canvas->setPixel(100, 100, 254, 254, 254);
		$canvas->invert();
	}

}

sub main {

	my ($w, $h) = (640, 480);
	#($w, $h) = (16*60, 9*60);

	my $frames = 60;
	for my $t (0 .. $frames-1) {
		my $fileName = sprintf("output-%02d.ppm", $t);

		my $canvas = AOC::Image::Canvas->new($w, $h, 255);
		for my $y (0 .. $h-1) {
			for my $x (0 .. $w-1) {

				#my $r = (($x+$t)/60 + ($y+$t)/60) % 2 ? 255 : 0;

				if ((int(($x+$t)/10) + int(($y+$t)/10)) % 2) {
					$canvas->setPixel($x, $y, 255, 255, 255);
				} else {
					$canvas->setPixel($x, $y, 0, 0, 0);
				}
				#$canvas->setPixel($x, $y, $r, 0, 0);
			}
		}

		muckAbout($canvas, $t);

		open (my $fh, '>:raw', $fileName) or die "cannot open: $!\n";
		my $img = $canvas->generatePPM();
		print $fh $img;
		close($fh);
		print "Generated $fileName\n";
	}
}

main();
