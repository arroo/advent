package AOC::2025::10::Solve;


use warnings;
use strict;

require Exporter;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

use AOC::Base qw(:all);
use AOC::Math qw(:all);
use AOC::Utils qw(:all);

use Math::LP qw(:types);
use Math::LP::Constraint qw(:types);

use Data::Dumper;
$Data::Dumper::Sortkeys = 1;

sub parseInput {
	my ($lines) = @_;

	my @buttons;

	for my $line (@$lines) {
		my ($lightDiagram, $buttons, $joltage) = $line =~ /\A\[(.+)\] (.+) \{(.+)\}\z/;

		my @b;
		for my $set (split / /, $buttons) {
			my ($thing) = $set =~ /\A\((.+)\)\z/;
			push @b, [split /,/, $thing];
		}

		push @buttons, [
			$lightDiagram,
			\@b,
			[split /,/, $joltage],
		];
	}

	return \@buttons;
}

sub solve1 {
	my ($desiredLights, $buttons, $joltage) = @_;

	my %seen;
	my @queue;
	push @queue, [0, '.' x length($desiredLights)];

	while (scalar @queue) {
		my $state = shift @queue;
		my ($presses, $lights) = @$state;

		return $presses if ($lights eq $desiredLights);
		next if (exists $seen{$lights});
		$seen{$lights} = undef;

		for my $b (@$buttons) {
			my $nextLights = $lights;
			for my $i (@$b) {
				substr($nextLights, $i, 1) = (substr($nextLights, $i, 1) eq '.') ? '#' : '.';
			}
			push @queue, [$presses+1, $nextLights];
		}
	}

	die "not solved " . Dumper(\@_) . "\n";
}

sub solve2 {
	my ($desiredLights, $buttons, $joltage) = @_;

	my $sep = ';';

	my $desiredJoltage = join($sep, @$joltage);

	#print Dumper($desiredJoltage, $joltage);

	my %seen;
	my @queue;
	push @queue, [
		0,
		join($sep, split //, '0' x scalar(@$joltage)),
	];

	while (scalar @queue) {
		my $state = shift @queue;
		my ($presses, $joltages) = @$state;

		#print Dumper($state);

		return $presses if ($joltages eq $desiredJoltage);
		next if (exists $seen{$joltages});
		$seen{$joltages} = undef;

		BUTTON:for my $b (@$buttons) {
			my @j = map {int} split /$sep/, $joltages;
			#print Dumper($joltages,\@j);
			for my $i (@$b) {
				$j[$i]++;

				# definitely can't solve by pressing more
				next BUTTON if ($j[$i] > $joltage->[$i]);
			}

			push @queue, [$presses+1, join($sep, @j)];
		}
	}
	die "not solved " . Dumper(\@_) . "\n";
}

sub partOne {
	my ($lines) = @_;

	my $buttons = parseInput($lines);

	return reduce(
		sub {
			my ($acc, $info) = @_;

			return $acc + solve1(@$info);
		},
		$buttons,
		0,
	);
}

sub solve3 {
	my ($desiredLights, $buttons, $joltage) = @_;

	my $lp = Math::LP->new();

	my @variables;
	my @objective;

	# each button has a variable number of presses, so they are the variables
	for my $i (0 .. $#$buttons) {
		my $v = Math::LP::Variable->new(
			'name' => "x$i",
			'is_int' => 1,
			'lower_bound' => 0,
			'value' => 0,
		);

		push @variables, $v;

		# objective is to minimize the number of presses, therefore
		# minimize the sum of all the variables
		push @objective, $v, 1;
	}
	my $obj_fn = Math::LP::LinearCombination->make(@objective);
	$lp->minimize_for($obj_fn);

	# iterate over joltages
	my @constraints;
	for my $i (0 .. $#$joltage) {

		# each machine is affected by some subset of buttons
		my @affectsMachine;
		for my $b (0 .. $#$buttons) {
			for my $m (@{$buttons->[$b]}) {
				if ($m == $i) {
					push @affectsMachine, $b;
				}
			}
		}

		# the constraint is variables (button presses) must sum to the joltage
		my $const = Math::LP::Constraint->new(
			'lhs' => Math::LP::LinearCombination->make(map {($variables[$_], 1)} @affectsMachine),
			'rhs' => $joltage->[$i],
			'type' => $EQ,
		);

		push @constraints, $const;
		$lp->add_constraint($const);
	}

	$lp->solve() or die "cannot solve " . Dumper(\@_);

	return $obj_fn->{'value'};
}

sub partTwo {
	my ($lines) = @_;

	return reduce(
		sub {
			my ($acc, $info, $i, $arr) = @_;

			#print "\033[2J";
			#print "\033[0;0H";
			my $n = $i+1;
			my $t = scalar @$arr;
			print "$n/$t\n";

			#

			return $acc + solve3(@$info);
		},
		parseInput($lines),
		0,
	);
}

1;
