package AOC::2022::01::Solve;


use warnings;
use strict;

require Exporter;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

use AOC::Base qw(:all);
use AOC::Math qw(:all);
use AOC::Utils qw(:all);

use Data::Dumper;
$Data::Dumper::Sortkeys = 1;

sub solve {
	my ($lines) = @_;

	return reduce(sub {
		my ($acc, $line, $i, $lines) = @_;

		if ($line eq '') {
			push @$acc, 0;
		} else {
			$acc->[$#$acc] += $line;
		}

		return $acc;

	},
	$lines,
	[0],
	);
}

sub partOne {
	my ($lines) = @_;

	my $calories = solve($lines);

	return maxRef($calories);
}

sub partTwo {
	my ($lines) = @_;

	my $calories = solve($lines);

	my @ordered = reverse sort @$calories;

	return sum(@ordered[0..2]);
}

1;
