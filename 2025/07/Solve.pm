package AOC::2025::07::Solve;


use warnings;
no warnings 'recursion'; # naughty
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

	my %grid;
	my $start;

	for my $y (0 .. $#$lines) {
		my @row = split //, $lines->[$y];
		for my $x (0 .. $#row) {
			my $char = $row[$x];
			if ($char eq 'S') {
				$start = "$x,$y";
			}

			if ($char eq '^') {
				$grid{"$x,$y"} = $char;
			}
		}
	}

	return \%grid, $start;
}

sub printGrid {
	my ($grid, $maxX, $maxY, $sleep) = @_;

	my $out = "\033[2J\033[0;0H";

	for (my $y = 0; $y < $maxY; $y++) {
		for (my $x = 0; $x < $maxX; $x++) {
			$out .= $grid->{"$x,$y"} // '.';
		}

		$out .= "\n";
	}

	print $out;
	sleep $sleep;
}

sub partOne {
	my ($lines) = @_;

	# for viz
	my $maxY = scalar @$lines;
	my $maxX = length($lines->[0]);

	my ($grid, $start) = parseInput($lines);

	print Dumper($grid, $start, $maxY, $maxX);

	my $out = 0;

	my @x = (split ',', $start)[0];
	for (my $y = 1; $y < $maxY; $y++) {
		my @next;
		for my $x (@x) {
			my $key = "$x,$y";
			if (defined $grid->{$key}) {
				my $char = $grid->{$key};
				if ($char eq '^') {
					my ($left, $right) = ($x-1, $x+1);
					my ($leftKey, $rightKey) = ("$left,$y", "$right,$y");
					if (not defined $grid->{$leftKey}) {
						push @next, $left;
					}

					if (not defined $grid->{$rightKey}) {
						push @next, $right;
					}

					if (not defined $grid->{$leftKey} or not defined $grid->{$rightKey}) {
						$out++;
					}

					$grid->{$leftKey} = $grid->{$rightKey} = '|';
				}

			} else { # nothing there, no split
				$grid->{$key} = '|';
				push @next, $x;
			}
		}

		@x = @next;
		print "$out\n";
		#printGrid($grid, $maxX, $maxY, 0);
	}

	return $out;
}

sub partTwo {
	my ($lines) = @_;

	# for viz
	my $maxY = scalar @$lines;
	my $maxX = length($lines->[0]);

	my ($grid, $start) = parseInput($lines);

	my %seen;
	my $f; $f = sub {
		my ($x, $y) = @_;

		my $key = "$x,$y";
		return $seen{$key} if (defined $seen{$key});

		if ($y >= $maxY) {
			$seen{$key} = 1;

		} elsif (defined $grid->{$key}) {
			$seen{$key} = $f->($x+1, $y+1) + $f->($x-1, $y+1);

		} else {
			$seen{$key} = $f->($x, $y+1);
		}

		return $f->($x, $y);
	};

	return $f->(split /,/, $start);
}

1;
