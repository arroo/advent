use strict;
use warnings;

use Test::More;

use AOC::Algorithms qw(AStar dijkstra reconstructPath);

# small weighted graph
my %graph = (
	a => [[b => 7], [c => 9], [f => 14]],
	b => [[a => 7], [c => 10], [d => 15]],
	c => [[a => 9], [b => 10], [d => 11], [f => 2]],
	d => [[b => 15], [c => 11], [e => 6]],
	e => [[d => 6], [f => 9]],
	f => [[a => 14], [c => 2], [e => 9]],
	z => [],
);
my $neighbours = sub { return @{$graph{$_[0]}} };

my ($distance, $previous) = @{dijkstra('a', $neighbours)};
is_deeply($distance, {a => 0, b => 7, c => 9, d => 20, e => 20, f => 11}, 'dijkstra distances');
is_deeply(reconstructPath($previous, 'e'), [qw(a c f e)], 'dijkstra path');
ok(!exists $distance->{z}, 'unreachable node has no distance');

my ($cost, $path) = AStar('a', 'e', $neighbours, sub { 0 });
is($cost, 20, 'AStar cost with zero heuristic');
is_deeply($path, [qw(a c f e)], 'AStar path');

is_deeply([AStar('a', 'z', $neighbours, sub { 0 })], [], 'AStar unreachable returns empty list');

($cost) = AStar('a', sub { $_[0] eq 'd' || $_[0] eq 'e' }, $neighbours, sub { 0 });
is($cost, 20, 'AStar with goal sub');

# random grids: AStar with manhattan heuristic must agree with dijkstra
srand(1);
for my $n (1 .. 20) {
	my ($w, $h) = (12, 9);
	my %cost = map { my $x = $_; map { ("$x,$_" => 1 + int(rand(9))) } 0 .. $h-1 } 0 .. $w-1;
	delete $cost{$_} for grep { rand() < 0.2 && $_ ne '0,0' } keys %cost;

	my $gridNeighbours = sub {
		my ($x, $y) = split /,/, $_[0];
		return map { [$_, $cost{$_}] } grep { exists $cost{$_} }
			map { join ',', $x + $_->[0], $y + $_->[1] } ([1,0], [-1,0], [0,1], [0,-1]);
	};

	my $goal = ($w-1) . ',' . ($h-1);
	my ($dist) = @{dijkstra('0,0', $gridNeighbours)};
	my ($aCost) = AStar('0,0', $goal, $gridNeighbours, sub {
		my ($x, $y) = split /,/, $_[0];
		return ($w-1 - $x) + ($h-1 - $y);
	});

	is($aCost, $dist->{$goal}, "random grid $n: AStar matches dijkstra");
}

done_testing();
