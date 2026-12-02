package AOC::2025::12::Solve;


use warnings;
use strict;

require Exporter;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

use feature qw(switch);
use List::Util qw(shuffle);

use AOC::Base qw(:all);
use AOC::Math qw(:all);
use AOC::Utils qw(:all);

use Data::Dumper;
$Data::Dumper::Sortkeys = 1;

sub parseInput {
	my ($lines) = @_;

	my $reset = "\e[0m";
	my @shapes;
	my $i=0;
	for (;;$i++) {
		last unless ($lines->[$i] =~ /\A\d+:\z/);

		my $j = 0;
		my %shape;
		my ($width, $height) = (0, 0);
		for (;$lines->[$i+$j+1] ne '';$j++) {
			my @l = split //, $lines->[$i+$j+1];
			for my $k (0 .. $#l) {
				my $col2 = 30 + scalar @shapes;
				my $col3 = 106 - scalar @shapes;
				my $col = "\e[${col2};${col3}m";
				$shape{"$j,$k"} = "$col$l[$k]$reset" if ($l[$k] eq '#');
			}

			$width = max($width, scalar(@l));
			$height++;
		}

		#push @shapes, [\%shape, $width, $height];
		push @shapes, \%shape;
		$i+=$j+1;
	}

	my @regions;
	for my $j ($i .. $#$lines) {
		my ($size, $counts) = split /: /, $lines->[$j];
		my ($width, $height) = split /x/, $size;
		my @count = split / /, $counts;
		push @regions, [[map {int} $width, $height], [map {int} @count]];
	}

	return \@shapes, \@regions;
}

sub solve1 {
	my ($region, $shapes) = @_;

	my ($width, $height) = @{$region->[0]};
	my @counts = @{$region->[1]};

	# since all shapes are at most 3x3 and the input is crafted to not overlap, just find if all shapes fit in a square with no nudging

	$width -= $width % 3;
	$height -= $height % 3;

	if ($width * $height >= sum(@counts) * 9) {
		return 1;
	}

	return 0;
}

sub partOne {
	my ($lines) = @_;

	my ($shapes, $regions) = parseInput($lines);
	print Dumper($shapes, $regions);

	return reduce(
		sub {
			my ($acc, $reg) = @_;

			return $acc + solve1($reg, $shapes);
		},
		$regions,
		0,
	);
}

sub rotate90 {
	my ($shape) = @_;

	my %out;

	# cheat since we know it's 3x3
	$out{"0,0"} = $shape->{"0,2"} // undef;
	$out{"0,1"} = $shape->{"1,2"} // undef;
	$out{"0,2"} = $shape->{"2,2"} // undef;

	$out{"1,0"} = $shape->{"0,1"} // undef;
	$out{"1,1"} = $shape->{"1,1"} // undef; # no change needed
	$out{"1,2"} = $shape->{"2,1"} // undef;

	$out{"2,0"} = $shape->{"0,0"} // undef;
	$out{"2,1"} = $shape->{"1,0"} // undef;
	$out{"2,2"} = $shape->{"2,0"} // undef;

	clearUndefKeys(\%out);

	return \%out;
}

sub mirror {
	my ($shape) = @_;

	my %out;

	# cheat since we know it's 3x3
	$out{"0,0"} = $shape->{"2,0"} // undef;
	$out{"0,1"} = $shape->{"2,1"} // undef;
	$out{"0,2"} = $shape->{"2,2"} // undef;

	$out{"1,0"} = $shape->{"1,0"} // undef;
	$out{"1,1"} = $shape->{"1,1"} // undef;
	$out{"1,2"} = $shape->{"1,2"} // undef;

	$out{"2,0"} = $shape->{"0,0"} // undef;
	$out{"2,1"} = $shape->{"0,1"} // undef;
	$out{"2,2"} = $shape->{"0,2"} // undef;

	clearUndefKeys(\%out);

	return \%out;
}

sub clearUndefKeys {
	my ($map) = @_;
	# clear out undef items
	for my $k (keys %$map) {
		if (not defined $map->{$k}) {
			delete $map->{$k};
		}
	}

	return;
}

sub stampWithOffset {
	my ($canvas, $stamp, $offset, $max) = @_;

	my ($oX, $oY) = @$offset;
	my ($mX, $mY) = @$max;

	my @coords;
	for my $k (keys %$stamp) {


		my ($x, $y) = split /,/, $k;
		my $rX = $x+$oX;
		my $rY = $y+$oY;
		my $c = "$rX,$rY";

		#print "checking $k @ ($c)\n";

		# check if current spot is taken or outside the canvas
		if (defined $canvas->{$c} or $rX >= $mX or $rY >= $mY) {

			# remove stamp point
			for my $oc (@coords) {
				delete $canvas->{$oc};
			}
			return undef;
		}

		$canvas->{$c} = $stamp->{$k};
		push @coords, $c;
	}


	return \@coords;
}

sub nextXYGen {
	my ($maxX, $maxY) = @_;

	return sub {
		my ($x, $y) = @_;

		if ($x+1 >= $maxX) {
			if ($y+1 >= $maxY) {
				return (-1, -1);
			}

			return (0, $y+1)
		}

		return ($x+1, $y);
	};
}

sub printCanvas {
	my ($canvas, $maxX, $maxY) = @_;

	return sub {
		my ($clear, @headers) = @_;

		if ($clear) {
			print "\033[2J";    #clear the screen
			print "\033[0;0H"; #jump to 0,0
		}

		for my $h (@headers) {
			print "$h\n";
		}

		for my $y (0 .. $maxY-1) {
			for my $x (0 .. $maxX-1) {
				print ($canvas->{"$x,$y"} // '.');
			}
			print "\n";
		}
	};
}

# take an array of shapes and filter out all the duplicates
sub uniqueShape {
	my ($shapes) = @_;

	my %unique;
	for my $s (@$shapes) {
		my $key = join(':', sort keys %$s);
		$unique{$key} = $s;
	}

	return values %unique;
}

sub printShape {
	my ($shape) = @_;

	printCanvas($shape, 3, 3)->();
}

sub solveRegion {
	my ($reg, $shapes, $header) = @_;

	my ($dim, $counts) = @$reg;
	my ($maxX, $maxY) = @$dim;

	print Dumper($maxX, $maxY, $counts);

	{
		my $max = $maxX * $maxY;
		my $desired = 0;
		for my $i (0 .. $#$shapes) {
			$desired += $counts->[$i] * scalar keys %{$shapes->[$i][1]};
		}

		return 0 if ($desired > $max);
	}

	my $nextXY = nextXYGen($maxX, $maxY);

	#my @stack;
	#my ($x, $y) = (0, 0);
	#while (sumRef($counts) > 0) {
	#	
	#}

	my %canvas;
	my $stampFn = sub {
		my ($x, $y, $stamp) = @_;
		return stampWithOffset(\%canvas, $stamp, [$x, $y], [$maxX, $maxY]);
	};

	my $print = printCanvas(\%canvas, $maxX, $maxY);

	my $f; $f = sub {
		my ($x, $y) = @_;

		if (sumRef($counts) <= 0) {
			return 1;
		}

		if ($x < 0 or $y < 0) {
			return 0;
		}

		my ($nX, $nY) = $nextXY->($x, $y);

		for my $s (@$shapes) {
			my ($pool, $shape) = @$s;

			next if ($counts->[$pool] <= 0);

			#print "trying to stamp down $pool at ($x,$y)\n";

			my $undo = $stampFn->($x, $y, $shape);
			next unless (defined $undo);

			my $subHeader = "($x,$y) (" . join('/', @$counts) . ")";
			$print->(1, $header, $subHeader);
			#sleep 1;

			$counts->[$pool]--;

			if ($f->($nX, $nY)) {
				return 1;
			}

			$counts->[$pool]++;
			for my $coord (@$undo) {
				delete $canvas{$coord};
			}
		}

		return $f->($nX, $nY);
	};

	return $f->(0, 0);
}

sub partTwo {
	my ($lines) = @_;

	my ($shapes, $regions) = parseInput($lines);

	# set up rotations and flips
	my @shapes;
	for my $i (0 .. $#$shapes) {
		print Dumper($shapes->[$i]);

		my $rot0 = $shapes->[$i];
		my $rot90 = rotate90($rot0);
		my $rot180 = rotate90($rot90);
		my $rot270 = rotate90($rot180);

		my $flip0 = mirror($rot0);
		my $flip90 = mirror($rot90);
		my $flip180 = mirror($rot180);
		my $flip270 = mirror($rot270);

		my @uniqueShapes = uniqueShape([
				$rot0, $rot90, $rot180, $rot270,
				$flip0, $flip90, $flip180, $flip270,
			]);

		push @shapes, map {[$i, $_]} @uniqueShapes;
	}

	for my $s (@shapes) {
		printShape($s->[1]);
		print "\n";
	}

	my $out = 0;
	for my $i (0 .. $#$regions) {
		my $reg = $regions->[$i];
		#print "$out/$i/".scalar(@$regions)."\n";
		$out++ if (solveRegion($reg, [shuffle @shapes], "$out/$i/" . scalar @$regions));


		#last;
	}

	return $out;
}

1;
