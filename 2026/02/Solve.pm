package AOC::2026::02::Solve;

use strict;
use warnings;

require Exporter;
use Data::Dumper;
$Data::Dumper::Sortkeys = 1;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

sub makeSteps {
	my () = @_;

	my %steps;
	my @colours = split //, 'roygbv';

	for (@colours) {
		my $c = $colours[0];

		push @colours, $c;
		for my $i (0 .. scalar @colours-1) {
			$steps{$c}{$colours[$i]} = $i;
		}

		shift @colours;
	}


	return \%steps;
}

sub parse {
	my ($line) = @_;

}

sub partOne {
	my ($lines) = @_;

	my $pos = 0;
	my $col = 'r';
	my $steps = makeSteps();

	for my $ins (split //, $lines->[0]) {
		$pos += $steps->{$col}{$ins};
		$col = $ins;
	}

	return $pos;
}

sub partTwo {
	my ($lines) = @_;

	my $steps = makeSteps();

	my $pos = 0;
	my $col = 'r';

	my %instructionCounts;
	for my $ins (split //, $lines->[0]) {
		$instructionCounts{$ins}++;
	}

	while (scalar keys %instructionCounts) {
		my @orderedWanted = sort { $steps->{$col}{$b} <=> $steps->{$col}{$a} } keys %{$steps->{$col}};
		for my $want (@orderedWanted) {
			next unless (exists $instructionCounts{$want});

			$pos += $steps->{$col}{$want} + 6 * ($instructionCounts{$want}-1);
			$col = $want;
			delete $instructionCounts{$want};
			last;
		}
	}

	return $pos;
}

1;
