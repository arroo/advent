#!/usr/bin/env perl

use warnings;
use strict;

use feature qw(switch);

use AOC::Base qw(:all);
use AOC::Math qw(:all);
use AOC::Utils qw(:all);

use Data::Dumper;
$Data::Dumper::Sortkeys = 1;

sub parse {
	my ($lines) = @_;

	my %grid;

	for my $y (0 .. $#$lines) {
		my @line = split //, $lines->[$y];
		for my $x (0 .. $#line) {
			if ($line[$x] eq '@') {
				$grid{"$x,$y"} = $line[$x];
			}
		}
	}

	return \%grid;
}

sub step {
	my ($grid) = @_;

	my @toRemove;

	for my $loc (keys %$grid) {
		my ($X, $Y) = split /,/, $loc;

		my $neighbours = 0;

		for my $y ($Y-1 .. $Y+1) {
			for my $x ($X-1 .. $X+1) {
				$neighbours++ if (defined $grid->{"$x,$y"});
			}
		}

		if ($neighbours < 5) {
			push @toRemove, $loc;
		}
	}

	for my $reachable (@toRemove) {
		delete $grid->{$reachable};
	}

	return scalar @toRemove;
}

sub solveOne {
	my ($lines) = @_;

	my $grid = parse($lines);

	return step($grid);
}

sub solveTwo {
	my ($lines) = @_;

	my $grid = parse($lines);
	my $out = 0;

	for (;;) {
		my $removed = step($grid);
		last unless ($removed);
		$out += $removed;
	}

	return $out;
}

main(\&solveOne, \&solveTwo);
