package AOC::Utils;

use strict;
use warnings;

require Exporter;

use Data::Dumper;

our @ISA = qw(Exporter);
our %EXPORT_TAGS = (
	'all' => [qw(
		flatten
		intersection
		intersectionHash
		groupByBlankLine
		slurp
		slurpIterate
		processLines
		processRegexMatch
		randomAccessReduce
		reduce
		reduceHash
		reduceHashKV
		reduceFn
		reduceRegex
		getSingleHashKey
		vennDiagram
		forEach
		randomAccessForEach
		transposeLines
		transpose

		makeInclusiveRangeTest
		atLeastOne
	)],
);
our @EXPORT_OK = (@{$EXPORT_TAGS{'all'}});

sub slurp {
	my @lines;

	while (<STDIN>) {
		chomp;
		push @lines, $_;
	}

	return \@lines;
}

sub slurpIterate {
	my ($fn) = @_;

	my $i = 0;
	while (<STDIN>) {
		chomp;
		$fn->($_, $i++);
	}
}

sub processLines {
	my ($fn, $lines) = @_;

	for my $i (0..$#$lines) {
		$fn->($i, $lines->[$i]);
	}
}

sub processRegexMatch {
	my ($re, $fn, $lines) = @_;

	for my $line (@$lines) {
		$fn->($line =~ $re);
	}

	return;
}

sub reduceHash {
	my ($cb, $hsh, $init) = @_;

	$init = $cb->($init, $hsh->{$_}, $_, $hsh) for keys %$hsh;

	return $init;
}

sub reduceHashKV {
	my ($cb, $hsh, $init) = @_;

	$init = $cb->($init, $_, $hsh->{$_}, $hsh) for keys %$hsh;

	return $init;
}

sub reduce {
	my ($cb, $arr, $init) = @_;

	$init = $cb->($init, $arr->[$_], $_, $arr) for (0..$#$arr);

	return $init;
}

sub reduceFn {
	my ($fn, $cb, $arr, $init) = @_;

	for my $i (0..$#$arr) {
		$init = $cb->($init, $fn->($arr->[$i], $i), $i, $arr);
	}

	return $init;
}

sub reduceRegex {
	my ($re, $cb, $arr, $init) = @_;

	my $fn = sub {
		my ($item, $i) = @_;

		return [$item =~ $re];
	};

	return reduceFn($fn, $cb, $arr, $init);
}

sub randomAccessReduce {
	my ($cb, $arr, $init) = @_;

	for (my $i = 0; defined $i && 0 <= $i && $i <= $#$arr; ) {
		($init, $i) = $cb->($init, $arr->[$i], $i, $arr);
	}

	return $init;
}

# flatten any level of array
sub flatten {
	return map { ref eq 'ARRAY' ? flatten(@$_) : $_ } @_;
}

# given an input that separates groups by blank lines, group them together
sub groupByBlankLine {
	my ($lines) = @_;

	my @groups;
	my @cur;

	for my $line (@$lines) {
		if ($line ne '') {
			push @cur, $line;

			next;
		}

		my @copy = @cur;
		push @groups, \@copy;
		@cur = ();
	}

	# last group
	push @groups, \@cur;

	return \@groups;
}

# given 2 array refs, return common elements from them
sub intersection {
	my ($A, $B) = @_;

	return intersectionHash(
		{ map { $_ => undef } @$A },
		{ map { $_ => undef } @$B },
	);
}

# given 2 hash refs, return common keys from them
sub intersectionHash {
	my ($A, $B) = @_;

	return [grep { exists $A->{$_} } keys %$B];
}

# take in hash ref that is assumed to have exactly 1 key in it and return that
sub getSingleHashKey {
	my ($hash) = @_;

	die "invalid single-key hash: " . Dumper($hash) if (scalar keys %$hash != 1);

	for my $key (keys %$hash) {
		return $key;
	}
}

# make a venn diagram based on 2 array refs
sub vennDiagram {
	my ($A, $B) = @_;

	my %AHash = map { $_ => undef } @$A;
	my %BHash = map { $_ => undef } @$B;

	my $both = intersectionHash(\%AHash, \%BHash);
	my @onlyA = grep { ! exists $BHash{$_} } @$A;
	my @onlyB = grep { ! exists $AHash{$_} } @$B;

	return \@onlyA, $both, \@onlyB;
}

sub forEach {
	my ($arr, $fn) = @_;

	for my $i (0 .. $#$arr) {
		$fn->($arr->[$i], $i, $arr);
	}

	return undef;
}

sub randomAccessForEach {
	my ($arr, $fn) = @_;

	for (my $i = 0; defined $i && 0 <= $i && $i <= $#$arr; ) {
		$i = $fn->($arr->[$i], $i, $arr);
	}

	return undef;
}

# transpose lines of characters
sub transposeLines {
	my ($lines) = @_;

	my @lines;

	for my $y (0 .. $#$lines) {
		my @yLine = split //, $lines->[$y];
		for my $x (0 .. $#yLine) {
			$lines[$x] .= $yLine[$x];
		}
	}

	return \@lines;
}

sub transpose {
	my ($arrs) = @_;

	my @transposed;

	for my $row (@$arrs) {
		for my $col (0 .. $#{$row}) {
			push @{$transposed[$col]}, $row->[$col];
		}
	}

	return \@transposed;
}

# close over a range and return a test indicating whether a value lies within it
sub makeInclusiveRangeTest {
	my ($lo, $hi) = @_;

	return sub {
		my ($val) = @_;

		return $lo <= $val && $val <= $hi;
	};
}

# take in a list of tests and return a test that returns true if at least one returns true
sub atLeastOne {
	my ($tests) = @_;

	return sub {
		my ($val) = @_;

		for my $t (@$tests) {
			return 1 if $t->($val);
		}

		return 0;
	};
}

1;
