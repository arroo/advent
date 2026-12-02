package AOC::2025::06::Solve;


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


}

sub partOne {
	my ($lines) = @_;

	my $out = 0;

	my @cols;
	for my $line (@$lines) {
		my $i = 0;
		for my $n (split /\s+/, $line) {
			#print "$n\n";
			push @{$cols[$i++]}, $n;
		}
	}

	print Dumper(\@cols);

	return reduce (
		sub {
			my ($acc, $col) = @_;

			my $fn;
			my $op = pop @$col;
			if ($op eq '+') {
				return $acc + sumRef($col);

			} elsif ($op eq '*') {
				return $acc + prodRef($col);

			} else {
				die Dumper($col);
			}

			return $acc;
		},
		\@cols,
		0,
	);

	return $out;
}

sub solveTwo1 {
	my ($lines) = @_;

	my $chars = reduce(
		sub {
			my ($acc, $line) = @_;

			push @$acc, [split //, $line];

			return $acc;
		},
		$lines,
		[],
	);

	my $out = 0;

	my $op;
	my $opSym;
	my $acc;
	my @square;
	for (my $cursor = 0; $cursor < scalar @{$chars->[0]}; $cursor++) { # assume square grid of characters
		my @col;
		for my $i (0 .. $#$chars) {
			next if ($chars->[$i][$cursor] eq ' ');
			push @col, $chars->[$i][$cursor];
		}

		if (not scalar @col) { # if all blanks, move on to next equation

			my $res = $op->(\@square);

			print '(' . join(" $opSym ", @square) . ") = $res\n";

			$out += $res;

			@square = ();
			$op = undef;

			next;
		}

		if (not defined $op) {
			$opSym = pop @col;
			$op = $opSym eq '*' ? \&prodRef : \&sumRef;
		}

		push @square, join('', @col);;
	}

	my $res = $op->(\@square);
	print '(' . join(" $opSym ", @square) . ") = $res\n";

	$out += $res;

	return $out;
}

sub solveTwo2 {
	my ($lines) = @_;

	my $out = 0;

	my @operands;
	my $op;
	my $opStr;
	for my $line (@{transposeLines($lines)}) {
		if ($line =~ /^\s+$/) {
			my $res = $op->(@operands);
			print '(' . join(" $opStr ", @operands) . ") = $res\n";
			$out += $res;
			$op = undef;
			@operands = ();
			next;
		}

		my $last = chop $line;
		if ($last eq '*') {
			$opStr = $last;
			$op = \&prod;
		} elsif ($last eq '+') {
			$opStr = $last;
			$op = \&sum;
		}

		$line =~ s/\s+//g;
		push @operands, $line;
	}

	my $res = $op->(@operands);
	print '(' . join(" $opStr ", @operands) . ") = $res\n";
	$out += $res;

	return $out;
}

sub partTwo {
	my ($lines) = @_;

	my $total = 0;
	my $product = 1;
	my @parsed = map {
		local $_ = $_;
		$_ =~ s/\s+//g;
		$_
	} @{transposeLines($lines)};

	my $i = 0;
	my $op;
	for (my $i = 0; $i < scalar @parsed; $i++) {

		if ($parsed[$i] =~ /[\+\*]$/) {
			$op = chop $parsed[$i];
		}

		print "$i: $op $parsed[$i]\n";

		if ($op eq '*') {
			if ($parsed[$i] eq '' or $i == $#parsed) {
				$total += $product;
				$product = 1;

			} else {
				$product *= $parsed[$i];
			}
		} elsif ($parsed[$i] ne '') {
			$total += $parsed[$i];
		}
	}

	return $total;
}

1;
