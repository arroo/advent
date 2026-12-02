package AOC::2023::04::Solve;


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
			my ($acc, $line) = @_;

			my ($id, $winningStr, $have) = split / *[:|] +/, $line;

			my %winning = map {$_=>undef} split / +/, $winningStr;

			my $won = 0;
			for my $num (split / +/, $have) {
				$won++ if (exists $winning{$num});
			}

			push @$acc, [$won, 1];

			return $acc;
		},
		$lines,
		[],
	);
}

sub partOne {
	my ($lines) = @_;

	return reduce(
		sub {
			my ($acc, $game) = @_;

			my ($won) = @$game;

			return $acc + ($won > 0 ? 2**($won-1) : 0);
		},
		parseInput($lines),
		0,
	);
}

sub partTwo {
	my ($lines) = @_;

	return reduce(
		sub {
			my ($acc, $game, $i, $arr) = @_;

			my ($won, $copies) = @$game;

			for my $n (0 .. $won-1) {
				$arr->[++$i][1]+=$copies;
			}

			return $acc + $copies;
		},
		parseInput($lines),
		0,
	);
}

1;
