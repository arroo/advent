package AOC::2025::05::Solve;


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

sub parseInput {
	my ($lines) = @_;

	my @ranges;

	my $i;
	for ($i = 0; $lines->[$i] ne ''; $i++) {
		push @ranges, [split /-/, $lines->[$i]];
	}

	$i++;

	my @available;
	for (; $i <= $#$lines; $i++) {
		push @available, $lines->[$i];
	}

	return \@ranges, \@available;
}

sub partOne {
	my ($lines) = @_;

	my ($ranges, $available) = parseInput($lines);
	#print Dumper($ranges, $available);

	my $out = 0;

	for my $ingredient (@$available) {
		for my $range (@$ranges) {
			my ($from, $to) = @$range;
			if (				$from <= $ingredient and $ingredient <= $to) {
				$out++;
				last;
			}
		}
	}

	return $out;
}

sub partTwo {
	my ($lines) = @_;

	my ($ranges, $available) = parseInput($lines);

	my @sorted = sort { $a->[0] <=> $b->[0] or $a->[1] <=> $b->[1] } @$ranges;

	my @final;

	my ($from, $to) = @{$sorted[0]};
	for (my $i = 1;$i < @sorted; $i++) {
		my ($nextFrom, $nextTo) = @{$sorted[$i]};

		if ($nextFrom <= $to+1 and $nextTo > $to) { # overlap that extends range
			$to = $nextTo;

		} elsif ($nextFrom > $to) { # no overlap whatsoever
			push @final, [$from, $to];
			($from, $to) = ($nextFrom, $nextTo);
		}
	}

	push @final, [$from, $to];

	my $out = 0;
	for my $range (@final) {
		my ($from, $to) = @$range;
		$out += $to - $from + 1;
	}


	return $out;
}

1;
