package AOC::2026::04::Solve;

use strict;
use warnings;

require Exporter;

use List::MoreUtils qw(natatime);

use Data::Dumper;
$Data::Dumper::Sortkeys = 1;

use AOC::Utils qw(reduce);

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

my $any = '?';

sub solve {
	my ($line) = @_;

	my @barcode = split //, $line;

	# for each subset of a certain size, fold them on top of each other
	SIZE: for my $size (1 .. scalar @barcode) {

		my @merged = ($any) x $size;

		for my $i (0 .. $#barcode) {
			my $colour = $barcode[$i];
			my $slot = \$merged[$i % $size];

			if ($colour eq $any) {

			} elsif ($$slot eq $any) {
				$$slot = $colour;

			} elsif ($$slot ne $colour) {
				next SIZE;
			}
		}

		return $size;
	}

	die "unsolvable: $line\n";
}

sub partOne {
	my ($lines) = @_;

	return reduce(
		sub {
			my ($acc, $line) = @_;

			return $acc + solve($line);
		},
		$lines,
		0,
	);
}

sub partTwo {
	my ($lines) = @_;

	return solve(join('', @$lines));
}

1;
