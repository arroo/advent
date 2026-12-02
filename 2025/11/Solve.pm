package AOC::2025::11::Solve;


use warnings;
use strict;

require Exporter;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

use feature qw(switch);

use Memoize;

use AOC::Base qw(:all);
use AOC::Math qw(:all);
use AOC::Utils qw(:all);

use Data::Dumper;
$Data::Dumper::Sortkeys = 1;

sub partOne {
	my ($lines) = @_;

	my %connections;
	for my $line (@$lines) {
		my ($server, $cons) = split /: /, $line;
		my @cons = split / /, $cons;
		$connections{$server} = \@cons;
	}

	print Dumper(\%connections);

	my $start = 'you';
	my $out = 'out';
	my $total = 0;

	my @queue = ([$start, {}]);
	while (scalar @queue) {
		my $node = shift @queue;
		my ($name, $seen) = @$node;

		$seen->{$name} = undef;

		for my $con (@{$connections{$name}}) {
			if ($con eq $out) {
				$total++;
			} elsif (not exists $seen->{$con}) {
				my %seencopy;
				for my $c (keys %$seen) {
					$seencopy{$c} = undef;
				}
				push @queue, [$con, \%seencopy];
			}
		}
	}

	return $total;
}

my $TOTAL = 0;

sub solve2 {
	my ($node, $graph, $seen, $fft, $dac, $pfx) = @_;


	if ($node eq 'out') {
		#print "$pfx$node: $TOTAL\n";
		return ($fft and $dac);
	}

	#print "$pfx$node\n";
	if (defined $seen->{$node}) {
		#return $seen->{$node};
	}

	my $total = 0;
	for my $con (@{$graph->{$node}}) {
		$total += solve2(
			$con, $graph, $seen,
			($fft or $con eq 'fft'),
			($dac or $con eq 'dac'),
			" $pfx",
		);
	}

	$seen->{$node} = $total;
	$TOTAL += $total;

	return $total;
}

sub partTwo {
	my ($lines) = @_;

	my %connections;
	for my $line (@$lines) {
		my ($server, $cons) = split /: /, $line;
		$connections{$server} = [split / /, $cons];
	}


	my $start = 'svr';
	my $out = 'out';
	my $total = 0;

	my $node = $start;
	#print "$start\n";

	memoize('solve2');

	return solve2($start, \%connections, {}, 0, 0, '');
}

1;
