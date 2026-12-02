package AOC::2021::06::Solve;


use warnings;
use strict;

require Exporter;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

use AOC::Base qw(:all);
use AOC::Math qw(:all);
use AOC::Utils qw(:all);

use Data::Dumper;

sub solve {
	my ($lines, $iterations) = @_;

	my %today;
	for my $f (split /,/, $lines->[0]) {
		$today{$f}++;
	}

	for my $i (1 .. $iterations) {
		my %tomorrow;
		for my $days (keys %today) {
			my $count = $today{$days};
			$days--;

			if ($days < 0) {
				$tomorrow{6} += $tomorrow{8} = $count;
			} else {
				$tomorrow{$days} += $count;
			}
		}

		%today = %tomorrow;
	}

	return sum(values %today);
}

sub partOne {
	my ($lines) = @_;

	return solve($lines, 80);
}

sub partTwo {
	my ($lines) = @_;

	return solve($lines, 256);
}

1;
