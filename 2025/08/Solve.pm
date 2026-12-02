package AOC::2025::08::Solve;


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

	my %grid;
	for my $line (@$lines) {
		$grid{$line} = undef;
	}

	return \%grid;
}

sub dist {
	my ($key1, $key2) = @_;

	return euclideanDistanceSquared([split /,/, $key1], [split /,/, $key2]);
}

sub partOne {
	my ($lines) = @_;

	my $grid = parseInput($lines);

	my %keyToCircuit;
	my %circuitToKeys;
	my %distances;
	#for my $key (keys %$grid) {
	for my $key (@$lines) {
		my $circuit = scalar keys %keyToCircuit;
		$keyToCircuit{$key} = $circuit;
		push @{$circuitToKeys{$circuit}}, $key;


		for my $dst (keys %$grid) {
			next if ($dst eq $key);

			$distances{$key}{$dst} = dist($key, $dst);
		}
	}

	print Dumper(\%keyToCircuit, \%circuitToKeys, \%distances);

	my @distances;
	my %seen;
	for my $src (keys %distances) {
		for my $dst (keys %{$distances{$src}}) {
			next if (exists $seen{"$dst;$src"});
			$seen{"$src;$dst"} = undef;
			push @distances, ["$src;$dst", $distances{$src}{$dst}];
		}
	}

	@distances = sort {$a->[1] <=> $b->[1] } @distances;
	print Dumper(\@distances);

	my $conns = 1000;
	for my $it (0 .. $conns-1) {
		my $i = $it;#*2;

		my ($first, $second) = split /;/, $distances[$i][0];
		my $lo = min($keyToCircuit{$first}, $keyToCircuit{$second});
		my $hi = max($keyToCircuit{$first}, $keyToCircuit{$second});

		next if ($hi == $lo);

		print "moving $hi (" . join(';', @{$circuitToKeys{$hi}}) . ") to $lo (" . join(';', @{$circuitToKeys{$lo}}) . ")\n";


		# move all of the hi circuits to lo
		for my $n (@{$circuitToKeys{$hi}}) {
			$keyToCircuit{$n} = $lo;
		}
		push @{$circuitToKeys{$lo}}, @{$circuitToKeys{$hi}};
		delete $circuitToKeys{$hi};
	}

	print Dumper(\%circuitToKeys);

	my @out = reverse sort { $a <=> $b } map { scalar @{$circuitToKeys{$_}} } keys %circuitToKeys;

	return prod(@out[0 .. 2]);

	my $out = 0;

	return $out;
}

sub partTwo {
	my ($lines) = @_;

	my $grid = parseInput($lines);

	my %keyToCircuit;
	my %circuitToKeys;
	my %distances;
	#for my $key (keys %$grid) {
	for my $key (@$lines) {
		my $circuit = scalar keys %keyToCircuit;
		$keyToCircuit{$key} = $circuit;
		push @{$circuitToKeys{$circuit}}, $key;


		for my $dst (keys %$grid) {
			next if ($dst eq $key);

			$distances{$key}{$dst} = dist($key, $dst);
		}
	}

	#print Dumper(\%keyToCircuit, \%circuitToKeys, \%distances);

	my @distances;
	for my $src (keys %distances) {
		for my $dst (keys %{$distances{$src}}) {
			push @distances, ["$src;$dst", $distances{$src}{$dst}];
		}
	}

	@distances = sort {$a->[1] <=> $b->[1] } @distances;
	#print Dumper(\@distances);

	for my $it (0 .. $#distances/2) {
		my $i = $it*2;

		my ($first, $second) = split /;/, $distances[$i][0];
		next if ($keyToCircuit{$first} == $keyToCircuit{$second});
		my $lo = min($keyToCircuit{$first}, $keyToCircuit{$second});
		my $hi = max($keyToCircuit{$first}, $keyToCircuit{$second});
		#my ($lo, $hi) = ($first, $second);
		#if (scalar @{$circuitToKeys{$first}} < scalar @{$circuitToKeys{$second}}) {
		#	($lo, $hi) = ($second, $first);
		#}

		#print "moving $hi (" . join(';', @{$circuitToKeys{$hi}}) . ") to $lo (" . join(';', @{$circuitToKeys{$lo}}) . ")\n";


		# move all of the hi circuits to lo
		for my $n (@{$circuitToKeys{$hi}}) {
			$keyToCircuit{$n} = $lo;
		}
		push @{$circuitToKeys{$lo}}, @{$circuitToKeys{$hi}};
		delete $circuitToKeys{$hi};


		if (1 == scalar keys %circuitToKeys) {
			my ($x1) = split /,/, $first;
			my ($x2) = split /,/, $second;

			return $x1 * $x2;
		#} else {
		#	my $count = scalar keys %circuitToKeys;
		#	print "$count circuits remaining\n";
		}
	}

	print Dumper(\%circuitToKeys);

	my @out = reverse sort { $a <=> $b } map { scalar @{$circuitToKeys{$_}} } keys %circuitToKeys;

	return prod(@out[0 .. 2]);

}

1;
