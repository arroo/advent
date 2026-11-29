#!/usr/bin/env perl

use warnings;
use strict;

use feature qw(switch);

use AOC::Base qw(:all);
use AOC::Math qw(:all);
use AOC::Utils qw(:all);

use Data::Dumper;
$Data::Dumper::Sortkeys = 1;

sub solve {
	my ($lines, $invalid) = @_;

	return reduce(
		sub {
			my ($acc, $line) = @_;

			# do something with the line...

			return $acc;
		},
		$lines,
		0,
	);
}

sub solveOne {
	my ($lines) = @_;

	return reduce(
		sub {
			my ($acc, $line) = @_;

			my $joltage = -1;
			my @digits = split //, $line;

			for my $first (0 .. $#digits-1) {
				my $tens = $digits[$first] * 10;
				for my $second ($first+1 .. $#digits) {
					my $t = $tens + $digits[$second];
					if ($t > $joltage) {
						$joltage = $t;
					}
				}
			}

			print "$line -> $joltage\n";

			return $acc + $joltage;
		},
		$lines,
		0,
	);
}

sub joltage {
	my ($d, $str, $len) = @_;

	if (length($str) == $len) {
		return $str;
	}

	for my $n (reverse 0 .. 9) {
		my $re = $n . ('.' x ($len - 1 - length($str)));
		my $rem = $len - 1 - length($str);
		$re = "$n.{$rem}";

		next unless $d =~ /$re/;

		return joltage($d =~ s/^.*?$n//r, "$str$n", $len);
	}
}

sub solveTwo {
	my ($lines) = @_;

	my $len = 12;

	return reduce(
		sub {
			my ($acc, $line) = @_;

			my $joltage = joltage($line, '', $len);

			print "$line -> $joltage\n";

			return $acc + $joltage;
		},
		$lines,
		0,
	);

}

main(\&solveOne, \&solveTwo);
