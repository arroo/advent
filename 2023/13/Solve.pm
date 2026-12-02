package AOC::2023::13::Solve;


use warnings;
use strict;

require Exporter;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

use threads;

use AOC::Base qw(:all);
use AOC::Math qw(:all);
use AOC::Utils qw(:all);

use Data::Dumper;
$Data::Dumper::Sortkeys = 1;

use constant ash  => '.';
use constant rock => '#';

sub parseInput {
	my ($lines) = @_;

	return reduce(
		sub {
			my ($acc, $line) = @_;

			if ($line eq '') {
				push @$acc, [];
				return $acc;
			}

			push @{$acc->[-1]}, $line;

			return $acc;
		},
		$lines,
		[[]],
	);
}

sub solve {
	my ($lines, $reflectionFn) = @_;

	my $threads = reduce(
		sub {
			my ($acc) = @_;

			push @$acc, threads->create(
				sub {
					my ($frame, $i) = @_;

					if ((my $row = $reflectionFn->($frame)) > 0) {
						return 100*$row;

					} elsif ((my $col = $reflectionFn->(transposeLines($frame))) > 0) {
						return $col;

					} else {
						die "frame $i has no reflection: " . Dumper($frame, transposeLines($frame));
						# what does this do in threads?
					}

					return -1;
				},
				@_[1 .. $#_],
			);

			return $acc;
		},
		parseInput($lines),
		[],
	);

	return reduce(
		sub {
			my ($acc, $thread) = @_;

			return $acc + $thread->join();
		},
		$threads,
		0,
	);
}

sub partOne {
	my ($lines) = @_;

	return solve(
		$lines,
		sub {
			my ($frame) = @_;

			FRAME: for my $i (0 .. $#$frame - 1) {
				for my $j (0 .. $i) {

					my $lower = $i - $j;
					my $upper = $i + $j + 1;

					if ($upper > $#$frame) {
						last;
					}

					if ($frame->[$upper] ne $frame->[$lower]) {
						next FRAME;
					}
				}

				return $i+1;
			}

			return -1;
		},
	);
}

sub partTwo {
	my ($lines) = @_;

	return solve(
		$lines,
		sub {
			my ($frame) = @_;

			FRAME: for my $i (0 .. $#$frame - 1) {
				my $foundDiff = 0;
				for my $j (0 .. $i) {

					my $lower = $i - $j;
					my $upper = $i + $j + 1;

					if ($upper > $#$frame) {
						last;
					}

					# stringwise ^ will turn matching characters into a null byte
					# https://stackoverflow.com/questions/4709537/fast-way-to-find-difference-between-two-strings-of-equal-length-in-perl
					my $diff = scalar grep { $_ != 0 } unpack("c*", $frame->[$upper] ^ $frame->[$lower]);

					if ($diff == 1) {
						$foundDiff++;
					}

					if ($diff > 1) {
						next FRAME;
					}
				}

				if ($foundDiff == 1) {
					return $i+1;
				}
			}

			return -1;
		},
	);
}

1;
