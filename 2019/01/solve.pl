#!/usr/bin/env perl

use warnings;
use strict;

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

sub solveOne {
	my ($lines) = @_;

	return reduce(
		sub {
			my ($acc, $mass) = @_;

			return $acc + floor($mass/3) - 2;
		},
		$lines,
		0,
	);
}

sub solveTwo {
	my ($lines) = @_;

	return reduce(
		sub {
			my ($acc, $mass) = @_;

			my $fuel = 0;
			for (;;) {
				my $res = floor($mass/3)-2;
				last if ($res <= 0);

				$fuel += $res;
				$mass = $res;
			}

			return $acc + $fuel;
		},
		$lines,
		0,
	);
}

main(\&solveOne, \&solveTwo, \&parse);
