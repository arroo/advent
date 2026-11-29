#!/usr/bin/env perl

use warnings;
use strict;

use threads;
use Thread::Queue;

use AOC::Image qw(:all);
use AOC::Image::Canvas;
use AOC::Image::Stamp qw(:all);

use Math::Trig qw(tanh);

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

	if (1) {
		#$canvas->setTransparency(1, 1, 1);
		#$canvas->setPixel(100, 100, 254, 254, 254);
		$canvas->invert();
	}

}

use constant PI => 4 * atan2(1, 1);

sub frame {
	my ($w, $h, $f) = @_;

	my $canvas = AOC::Image::Canvas->new($w, $h, 255);

	my @r = ($w+0.0, $h+0.0);
	my $t = (($f+0.0)/240) * 2 * PI;

	for my $y (0 .. $h-1) {
		for my $x (0 .. $w-1) {

			#print "($x, $y)\n";
			my @o = (0, 0, 0, 0);
			my @FC = ($x+0.0, ($h - 1 - $y)+0.0);

			#####
			# https://x.com/XorDev/status/1894123951401378051
			my @p = (
				($FC[0] * 2.0 - $r[0]) / $r[1],
				($FC[1] * 2.0 - $r[1]) / $r[1],
			);

			# v=p*(l+=4.-4.*abs(.7-dot(p,p)));
			my $l = 4.0 - 4.0 * abs(0.7 - ($p[0]*$p[0]+$p[1]*$p[1]));
			my @v = (
				$p[0] * $l,
				$p[1] * $l,
			);

			my @i = (0, 0);
			# for(;i.y++<8.;o+=(sin(v.xyyx())+1.)*abs(v.x-v.y))v+=cos(v.yx()*i.y+i+t)/i.y+.7;
			for (; $i[1]++ < 8.0;) {

				# v+=cos(v.yx()*i.y+i+t)/i.y+.7;
				my $v0 = $v[0];
				my $v1 = $v[1];
				$v[0] += cos($v1 * $i[1] + $i[0] + $t)/$i[1]+0.7;
				$v[1] += cos($v0 * $i[1] + $i[1] + $t)/$i[1]+0.7;

				# o+=(sin(v.xyyx())+1.)*abs(v.x-v.y)
				my $absV = abs($v[0]-$v[1]);
				$o[0] += (sin($v[0])+1.0)*$absV,
				$o[1] += (sin($v[1])+1.0)*$absV,
				$o[2] += (sin($v[1])+1.0)*$absV,
				#$o[3] += (sin($v[0])+1.0)*$absV,
			}


			# o=tanh(5.*exp(l.x-4.-p.y*vec4(-1,1,2,0))/o);
			$o[0] = tanh(5.0 * exp($l-4.0-$p[1]*-1.0) / $o[0]);
			$o[1] = tanh(5.0 * exp($l-4.0-$p[1]* 1.0) / $o[1]);
			$o[2] = tanh(5.0 * exp($l-4.0-$p[1]* 2.0) / $o[2]);
			#$o[3] = tanh(5.0 * exp($l-4.0-$p[1]* 0.0) / $o[3]);


			#####

			$canvas->setPixel($x, $y,
				int($o[0] * 255),
				int($o[1] * 255),
				int($o[2] * 255),
			);
		}
	}


	#muckAbout($canvas, $t);

	my $fileName = sprintf("output-perl-%03d.ppm", $f);
	open (my $fh, '>:raw', $fileName) or die "cannot open: $!\n";
	my $img = $canvas->generatePPM();
	print $fh $img;
	close($fh);
	print "Generated $fileName\n";
}

sub frames {
	my ($w, $h, @f) = @_;

	for my $f (@f) {
		frame($w, $h, $f);
	}

	my $tid = threads->tid();

	print "Thread $tid complete\n";
}

sub frameQueue {
	my ($w, $h, $q) = @_;

	while (defined (my $f = $q->dequeue())) {
		frame($w, $h, $f);
	}

	my $tid = threads->tid();
	print "Thread $tid complete\n";
}

sub main {

	my ($w, $h) = (640, 480);
	($w, $h) = (16*60, 9*60);

	my $maxThreads = 16;
	my $frames = 240;

	#$frames = 60;

	my $q = Thread::Queue->new(map { $_ } 0 .. $frames-1);
	$q->end();

	for (1 .. $maxThreads) {
		threads->create(\&frameQueue, $w, $h, $q);
	}

	# wait for all threads to finish
	for my $thr (threads->list()) {
		$thr->join();
	}

	`ffmpeg -i output-perl-%03d.ppm -r 60 output-perl.mp4 -y`;
	#`rm *.ppm`;
}

main();
