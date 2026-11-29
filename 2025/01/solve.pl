#!/usr/bin/env perl

use warnings;
use strict;

use feature qw(switch);

use AOC::Base qw(:all);
use AOC::Math qw(:all);
use AOC::Utils qw(:all);

use Data::Dumper;
$Data::Dumper::Sortkeys = 1;

my %numNames = (
	0 => 'zero',
	1 => 'one',
	2 => 'two',
	3 => 'three',
	4 => 'four',
	5 => 'five',
	6 => 'six',
	7 => 'seven',
	8 => 'eight',
	9 => 'nine',
	10 => 'ten',
	11 => 'eleven',
	12 => 'twelve',
	13 => 'thirteen',
	14 => 'fourteen',
	15 => 'fifteen',
	16 => 'sixteen',
	17 => 'seventeen',
	18 => 'eighteen',
	19 => 'nineteen',
	20 => 'twenty',
	30 => 'thirty',
	40 => 'forty',
	50 => 'fifty',
	60 => 'sixty',
	70 => 'seventy',
	80 => 'eighty',
	90 => 'ninety',
	100 => 'hundred',
);

my %numSuffixes = (
	'10' => 'teen';
);

sub numToName {
	my ($x) = @_;

	
}

sub solveOne {
	my ($lines) = @_;

	my $dial = 50;
	my $out = 0;

	for my $line (@$lines) {
		my ($dir, $num) = ($line =~ m/\A([RL])(\d+)\z/);

		if ($dir eq 'L') {$num *= -1;}

		my $oldDial = $dial;

		$dial += $num;


		$dial = $dial % 100;
		if ($dial == 0) {
			$out++;
		}

		print "$dir, $num ($oldDial -> $dial) (out:$out)\n";
	}


	return $out;
}

sub solveTwo {
	my ($lines) = @_;

	my $out = 0;
	my $dial = 50;

	print "the dial starts by pointing at $dial\n";

	for my $line (@$lines) {
		my ($dir, $num) = ($line =~ m/\A([RL])(\d+)\z/);

		my $by = $dir eq 'L' ? -$num : $num;

		print "The dial is rotated $line to point at ";


		my $div = int($num / 100);
		my $old = $dial;
		$dial = ($dial + $by) % 100;
		print "$dial";

		if ($old > $dial and $dir eq 'R' # moved right and wrapped around
			or $old < $dial and $dir eq 'L' and $old != 0 # moved left and wrapped around (not starting at 0)
			or $dial == 0 # landed on 0
		) {
			$div++;
		}

		if ($div != 0) {
			$out += $div;

			my $times = '';
			if ($div == 1) {
				$times = 'once';
			} elsif ($div == 2) {
				$times = 'twice';
			} elsif ($div == 3) {
				$times = 'thrice';
			} else {
				$times = "$div times";
			}

			print "; during this rotation, it points at 0 $times";
		}

		print ".\n";
	}

	return $out;
}

main(\&solveOne, \&solveTwo);
