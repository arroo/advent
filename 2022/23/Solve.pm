package AOC::2022::23::Solve;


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

sub key {
	return join(',', @_);
}

sub coord {
	return split /,/, $_[0];
}

sub parseInput {
	my ($lines) = @_;

	return reduce(sub {
		my ($acc, $line, $i, $lines) = @_;

		my @chars = split //, $line;
		for my $j (0 .. $#chars) {
			if ($chars[$j] eq '#') {
				$acc->{key($j, $i)} = undef;
			}
		}

		return $acc;
	},
	$lines,
	{},
	);
}

sub partOne {
	my ($lines) = @_;

	my $map = parseInput($lines);

	return Dumper($map);

	return reduce(sub {
		my ($acc, $line, $i, $lines) = @_;

		return $acc;
	},
	$lines,
	0,
	);
}

sub partTwo {
	my ($lines) = @_;

	return reduce(sub {
		my ($acc, $line, $i, $lines) = @_;

		return $acc;
	},
	$lines,
	0,
	);
}

1;
