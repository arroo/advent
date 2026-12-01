package AOC::2026::01::Solve;

use strict;
use warnings;

require Exporter;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

sub partOne {
	my ($lines) = @_;

	my %ids;

	for my $line (@$lines) {
		$ids{$line} //= 0;
		$ids{$line} += 1;
	}

	my @sorted = sort {$ids{$b} <=> $ids{$a}}  keys %ids;

	return $sorted[0] * $sorted[1] * $sorted[2];
}

sub partTwo {
	my ($lines) = @_;

	my %ids;

	for my $line (@$lines) {
		$ids{$line} //= 0;
		$ids{$line} += 1;
	}

	my @sorted = sort {$ids{$a} <=> $ids{$b}}  keys %ids;

	return $sorted[0] * $sorted[1] * $sorted[2];
}

1;
