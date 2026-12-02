package AOC::2019::01::Solve;


use warnings;
use strict;

require Exporter;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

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

sub partOne {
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

sub partTwo {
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

1;
