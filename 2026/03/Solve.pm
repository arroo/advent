package AOC::2026::03::Solve;

use strict;
use warnings;

require Exporter;

use AOC::Base qw(parseGrid keyCoords coordsKey);

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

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

			if ($x+$size > $maxX or $y +$size>$maxY) {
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

	POINT: for my $point (keys %$grid) {
		# assumt it's top left of square
		my ($x, $y) = keyCoords($point);
		for (my $rightXOffset = 1; $x+$rightXOffset <= $maxX; $rightXOffset++) {
			for (my $rightYOffset = 0; $y+$rightYOffset <= $maxY; $rightYOffset++) {

				my ($rX, $rY) = ($x+$rightXOffset, $y+$rightYOffset);
				my $topRight = coordsKey($rX, $rY);

				my $bottomLeft = coordsKey($x-$rightYOffset, $y+$rightXOffset);
				my $bottomRight = coordsKey($rX-$rightYOffset, $rY+$rightXOffset);

				if (exists $grid->{$topRight} and
					exists $grid->{$bottomLeft} and
					exists $grid->{$bottomRight}) {
					$squares++;
				}

				# check bounds of bottoms
				if ($x-$rightYOffset < 0 or $rY+$rightXOffset > $maxY) {
					#next POINT;
				}
			}
		}
	}

	return $squares;
}

1;
