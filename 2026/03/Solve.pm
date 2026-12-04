package AOC::2026::03::Solve;

use strict;
use warnings;

require Exporter;

use AOC::Base qw(parseGrid keyCoords coordsKey);
use AOC::Math qw(min);

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo partTwoClaude);

my $tree = '#';

sub partOne {
	my ($lines) = @_;

	my ($grid, $maxX, $maxY) = parseGrid($lines);
	my $squares = 0;

	# filter out non-trees
	for my $p (grep { $grid->{$_} ne $tree} keys %$grid) {
		delete $grid->{$p};
	}

	POINT: for my $point (keys %$grid) {
		# assume it's top left of square
		my ($x, $y) = keyCoords($point);
		for (my $size = 1;; $size++) {
			my $topRight = coordsKey($x+$size, $y);
			my $bottomLeft = coordsKey($x, $y+$size);
			my $bottomRight = coordsKey($x+$size, $y+$size);

			if (exists $grid->{$topRight} and
				exists $grid->{$bottomLeft} and
				exists $grid->{$bottomRight}) {

				$squares++;
			}

			if ($x+$size > $maxX or $y+$size>$maxY) {
				next POINT;
			}
		}
	}

	return $squares;
}

sub partTwo {
	my ($lines) = @_;

	my ($grid, $maxX, $maxY) = parseGrid($lines);
	my $squares = 0;

	#filter out non-trees
	for my $p (grep { $grid->{$_} ne $tree } keys %$grid) {
		delete $grid->{$p};
	}

	for my $p1 (keys %$grid) {
		my ($x1, $y1) = keyCoords($p1);

		for my $p2 (keys %$grid) {
			next if ($p1 eq $p2);

			my ($x2, $y2) = keyCoords($p2);

			my $dx = $x2-$x1;
			my $dy = $y2-$y1;

			# p1 -> p2 top of square or bust
			next unless ($dx > 0 and $dy >= 0);

			my $bl = coordsKey($x1-$dy, $y1+$dx);
			my $br = coordsKey($x2-$dy, $y2+$dx);

			if (exists $grid->{$bl} and exists $grid->{$br}) {
				$squares++;
			}
		}
	}

	return $squares;
}

# Pairwise version: treat every ordered pair of trees (P, Q) as a candidate
# square edge v = Q - P and check the other two corners, P + rot(v) and
# Q + rot(v), where rot(dx, dy) = (-dy, dx). A square's four edge vectors are
# 90-degree rotations of each other, so exactly one has dx >= 1, dy >= 0;
# restricting to that half-open quadrant counts each square once.
sub partTwoClaude {
	my ($lines) = @_;

	my ($grid) = parseGrid($lines);
	my @trees = map { [keyCoords($_)] } grep { $grid->{$_} eq $tree } keys %$grid;

	my $squares = 0;
	for my $p (@trees) {
		my ($px, $py) = @$p;
		for my $q (@trees) {
			my ($dx, $dy) = ($q->[0] - $px, $q->[1] - $py);
			next if $dx < 1 or $dy < 0;

			my $bottomLeft = coordsKey($px - $dy, $py + $dx);
			my $bottomRight = coordsKey($q->[0] - $dy, $q->[1] + $dx);

			if (($grid->{$bottomLeft} // '') eq $tree and
				($grid->{$bottomRight} // '') eq $tree) {
				$squares++;
			}
		}
	}

	return $squares;
}

1;
