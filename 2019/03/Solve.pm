package AOC::2019::03::Solve;


use warnings;
use strict;

require Exporter;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

use feature qw(switch);
use POSIX;

use AOC::Base qw(:all);
use AOC::Math qw(:all);
use AOC::Utils qw(:all);

use Data::Dumper;
$Data::Dumper::Sortkeys = 1;

sub parse {
	my ($lines) = @_;

	return $lines;
}

sub createLineSegments {
	my ($line) = @_;

	my @segments;
	my ($x, $y) = (0, 0);

	for my $len (split /,/, $line) {
		my $dir = substr($len, 0, 1, '');

		print "move ($x, $y) $dir $len\n";

		my ($dx, $dy) = ($x, $y);
		$dx += $len if ($dir eq 'L');
		$dx -= $len if ($dir eq 'R');
		$dy += $len if ($dir eq 'U');
		$dy -= $len if ($dir eq 'D');

		push @segments, [$x, $y, $dx, $dy];
		($x, $y) = ($dx, $dy);
	}

	return \@segments;
}

sub signalDistance {
	my ($pt, $wires) = @_;

	my $dist = 0;
	for my $ln (@$wires) {

		if (pointOnLineSegment(@$pt, @$ln)) {

			return $dist + manhattan(@$pt, @$ln);

		}

		$dist += manhattan(@$ln);
	}

	return;
}

sub partOne {
	my ($lines) = @_;

	my $one = createLineSegments($lines->[0]);
	my $two = createLineSegments($lines->[1]);

	my @intersections;
	for my $seg1 (@$one) {

		for my $seg2 (@$two) {
			my $intersection = lineSegmentLineSegmentIntersection(@$seg1, @$seg2);

			if (defined $intersection and not ($intersection->[0] == 0 and $intersection->[1] == 0)) {
				push @intersections, $intersection;
			}
		}
	}
	print Dumper(\@intersections);

	return min(map {manhattan(0, 0, @$_)} @intersections);
}

sub partTwo {
	my ($lines) = @_;

	my $one = createLineSegments($lines->[0]);
	my $two = createLineSegments($lines->[1]);

	my @intersections;
	for my $seg1 (@$one) {

		for my $seg2 (@$two) {
			my $intersection = lineSegmentLineSegmentIntersection(@$seg1, @$seg2);

			if (defined $intersection and not ($intersection->[0] == 0 and $intersection->[1] == 0)) {
				push @intersections, $intersection;
			}
		}
	}

	my @signalDistances;
	for my $intersection (@intersections) {
		push @signalDistances, signalDistance($intersection, $one) + signalDistance($intersection, $two);
	}

	return min(@signalDistances);
}

1;
