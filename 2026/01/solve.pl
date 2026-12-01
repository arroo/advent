#!/usr/bin/env perl

use warnings;
use strict;

use feature qw(switch);
use List::Util qw(shuffle);

use AOC::Base qw(:all);
use AOC::Math qw(:all);
use AOC::Utils qw(:all);

use Data::Dumper;
$Data::Dumper::Sortkeys = 1;

sub solveOne {
	my ($lines) = @_;

	my %ids;

	for my $line (@$lines) {
		$ids{$line} //= 0;
		$ids{$line} += 1;
	}

	my @sorted = sort {$ids{$b} <=> $ids{$a}}  keys %ids;

	return $sorted[0] * $sorted[1] * $sorted[2];
}

sub solveTwo {
	my ($lines) = @_;

	my %ids;

	for my $line (@$lines) {
		$ids{$line} //= 0;
		$ids{$line} += 1;
	}

	my @sorted = sort {$ids{$a} <=> $ids{$b}}  keys %ids;

	return $sorted[0] * $sorted[1] * $sorted[2];
}

main(\&solveOne, \&solveTwo);
