package AOC::2021::01::Solve;


use warnings;
use strict;

require Exporter;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

use AOC::Utils;

use Data::Dumper;

sub solve {
	my ($input, $windowSize) = @_;

	my $incs = 0;

	for my $i ($windowSize .. $#$input) {
		if ($input->[$i] > $input->[$i - $windowSize]) {
			$incs++;
		}
	}

	return $incs;
}

sub partOne {
	my ($input) = @_;

	return solve($input, 1);
}

sub partTwo {
	my ($input) = @_;

	return solve($input, 3);
}

1;
