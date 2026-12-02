package AOC::2021::02::Solve;


use warnings;
use strict;

require Exporter;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

use AOC::Utils qw(slurp reduceFn);

use Data::Dumper;

sub solve {
	my ($lines, $fn, $init) = @_;

	my $result = reduceFn(
		sub {
			my ($line) = @_;

			return $line =~ m/(.+) (\d+)/;
		},
		$fn,
		$lines,
		$init,
	);

	return $result->[0] * $result->[1];
}

sub partOne {
	my ($lines) = @_;

	return solve($lines,
		sub {
			my ($acc, $direction, $amount) = @_;


			my ($horizontal, $depth) = @$acc;

			if ($direction eq 'forward') {
				$horizontal += $amount;
			} elsif ($direction eq 'down') {
				$depth += $amount;
			} elsif ($direction eq 'up') {
				$depth -= $amount;
			} else {
				print "unknown direction $direction\n";
			}

			return [$horizontal, $depth];
		},
		[0, 0],
	);
}

sub partTwo {
	my ($lines) = @_;

	return solve($lines,
		sub {
			my ($acc, $direction, $amount) = @_;

			my ($horizontal, $depth, $aim) = @$acc;

			if ($direction eq 'forward') {
				$horizontal += $amount;
				$depth += $aim * $amount;
			} elsif ($direction eq 'down') {
				$aim += $amount;
			} elsif ($direction eq 'up') {
				$aim -= $amount;
			} else {
				print "unknown direction $direction\n";
			}

			return [$horizontal, $depth, $aim];
		},
		[0, 0, 0],
	);
}

1;
