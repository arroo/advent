package AOC::2023::09::Solve;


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

	return reduce(
		sub {
			my ($acc, $line, $i) = @_;

			my @history = split / /, $line;

			push @$acc, \@history;

			return $acc;
		},
		$lines,
		[],
	);
}

sub solve {
	my ($history) = @_;

	my $seenNonzero;
	for my $h (@$history) {
		if ($h != 0) {
			$seenNonzero = 1;
			last;
		}
	}

	return 0 unless ($seenNonzero);

	my @diffs;
	for (my $i = 1; $i < scalar @$history; $i++) {
		push @diffs, $history->[$i] - $history->[$i-1];
	}

	return $history->[-1] + solve(\@diffs);
}

sub partOne {
	my ($lines) = @_;

	my $parsed = parseInput($lines);

	return reduce(
		sub {
			my ($acc, $history) = @_;

			return $acc + solve($history);
		},
		$parsed,
		0,
	);
}

sub partTwo {
	my ($lines) = @_;

	my $parsed = parseInput($lines);

	return reduce(
		sub {
			my ($acc, $history) = @_;

			return $acc + solve([reverse @$history]);
		},
		$parsed,
		0,
	);;
}

1;
