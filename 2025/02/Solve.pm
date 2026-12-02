package AOC::2025::02::Solve;


use warnings;
use strict;

require Exporter;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

use feature qw(switch);

use AOC::Base qw(:all);
use AOC::Math qw(:all);
use AOC::Utils qw(:all);

use Data::Dumper;
$Data::Dumper::Sortkeys = 1;

sub isInvalidID1 {
	my ($id) = @_;

	my $length = length($id);
	my $midpoint = int($length / 2);

	return substr($id, 0, $midpoint) eq substr($id, $midpoint);

	return 0;
}

sub solve {
	my ($lines, $invalid) = @_;

	return reduce(
		sub {
			my ($acc, $range) = @_;

			my ($start, $end) = split /-/, $range;
			for my $i ($start .. $end) {
				if ($invalid->($i)) {
					$acc += $i;
				}
			}

			return $acc;
		},
		[split /,/, $lines->[0]],
		0,
	);
}

sub partOne {
	my ($lines) = @_;

	return solve($lines, \&isInvalidID1);
}

sub isInvalidID2 {
	my ($id) = @_;

	for my $i (1 .. length($id)/2) {
		my $times = length($id) / $i;
		my $test = substr($id, 0, $i);

		if ($test x $times eq $id) {
			return 1;
		}
	}

	return 0;
}

sub partTwo {
	my ($lines) = @_;

	my $expected = 20077272987;

	for my $range (split /,/, $lines->[0]) {
		my ($start, $end) = split /-/, $range;




	}

	return solve($lines, \&isInvalidID2);
}

1;
