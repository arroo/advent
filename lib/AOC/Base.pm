package AOC::Base;

use strict;
use warnings;

require Exporter;

use AOC::Utils qw(:all);

use Data::Dumper;

our @ISA = qw(Exporter);
our %EXPORT_TAGS = (
	'all' => [qw(
		main
		keyCoords
		coordsKey
		parseGrid
		walkWhile
		upWhile
		downWhile
		leftWhile
		rightWhile
		upLeftWhile
		upRightWhile
		downLeftWhile
		downRightWhile
		cardinalNeighbours
		cardinalNeighbourKeys
	)],
);
our @EXPORT_OK = (@{$EXPORT_TAGS{'all'}});

my $keySep = ',';

sub keyCoords {
	return (split /$keySep/, $_[0]);
}

sub coordsKey {
	return join($keySep, @_);
}

sub parseGrid {
	my ($lines) = @_;

	my $maxX = 0;
	my $map = reduce(
		sub {
			my ($acc, $line, $y) = @_;

			my @chars = split //, $line;
			for my $x (0 .. $#chars) {
				$acc->{coordsKey($x,$y)} = $chars[$x];

				if ($x > $maxX) {
					$maxX = $x;
				}
			}

			return $acc;
		},
		$lines,
		{},
	);

	if (wantarray) {
		return ($map, $maxX, $#$lines);
	}

	return $map;
}

# walk from (x, y) one [dx, dy] step at a time, collecting points while condF holds
sub walkWhile {
	my ($x, $y, $direction, $condF) = @_;

	my ($dx, $dy) = @$direction;

	my @out;

	for (; $condF->($x, $y); ($x, $y) = ($x+$dx, $y+$dy)) {
		push @out, [$x, $y];
	}

	return \@out;
}

sub upWhile        { return walkWhile($_[0], $_[1], [ 0, -1], $_[2]); }
sub downWhile      { return walkWhile($_[0], $_[1], [ 0,  1], $_[2]); }
sub leftWhile      { return walkWhile($_[0], $_[1], [-1,  0], $_[2]); }
sub rightWhile     { return walkWhile($_[0], $_[1], [ 1,  0], $_[2]); }
sub upLeftWhile    { return walkWhile($_[0], $_[1], [-1, -1], $_[2]); }
sub upRightWhile   { return walkWhile($_[0], $_[1], [ 1, -1], $_[2]); }
sub downLeftWhile  { return walkWhile($_[0], $_[1], [-1,  1], $_[2]); }
sub downRightWhile { return walkWhile($_[0], $_[1], [ 1,  1], $_[2]); }

sub cardinalNeighbours {
	my @vector = @_;

	my @neighbours;
	for my $i (0 .. $#vector) {
		$vector[$i]+=1;
		push @neighbours, [@vector];

		$vector[$i]-=2;
		push @neighbours, [@vector];

		$vector[$i]+=1;
	}

	return \@neighbours;
}

sub cardinalNeighbourKeys {
	my ($key) = @_;

	return [map {coordsKey(@$_)} @{cardinalNeighbours(keyCoords($key))}];
}

sub main {
	my ($solveOne, $solveTwo, $parse) = @_;

	my $input = slurp();

	# solvers may modify the lines they are given
	my @original = @$input;

	my $part = 2;
	my $solver = $solveTwo;
	if (scalar @ARGV >= 1 and $ARGV[0] eq '1') {
		$part = 1;
		$solver = $solveOne;
	}

	$parse //= sub {return @_};

	my $solution = $solver->($parse->($input));

	print "$solution\n";
	STDOUT->flush();

	recordSolution(\@original, $part, $solution);
}

# year and day from the directory a solution runs in (.../YYYY/DD), or AOC_YEAR/AOC_DAY
sub puzzleDate {
	require Cwd;

	my ($year, $day) = (Cwd::getcwd() =~ m{/(\d{4})/(\d{1,2})$});

	$year = $ENV{'AOC_YEAR'} // $year;
	$day = $ENV{'AOC_DAY'} // $day;

	return if !defined $year || !defined $day;

	return ($year, $day + 0);
}

# store the answer when the run used the day's real input; sample runs are ignored
# runs after the solution is printed, so a failure here can't hide the answer
sub recordSolution {
	my ($lines, $part, $solution) = @_;

	return if !defined $solution || $solution =~ /^\s*$/;

	my ($year, $day) = puzzleDate();
	return if !defined $year;

	require AOC::DB;

	my $dbh = AOC::DB::connectDB();

	my $real = AOC::DB::input($dbh, $year, $day, Cwd::getcwd());
	return if !AOC::DB::sameInput($lines, $real);

	my $attempt = AOC::DB::recordAttempt($dbh, $year, $day, $part, $solution);
	my $correct = AOC::DB::correctAnswer($dbh, $year, $day, $part);

	# a correct answer's run count no longer changes, so it isn't shown
	my $status =
		$attempt->{'is_new'} ? 'new answer recorded' :
		($attempt->{'verdict'} // '') eq 'correct' ? 'seen before' :
		"seen before (run $attempt->{'runs'})";
	if (defined $correct) {
		$status .= $correct eq $attempt->{'answer'} ? ', correct' : ", correct answer is $correct";
	} elsif (defined $attempt->{'verdict'}) {
		$status .= ", $attempt->{'verdict'}";
	}

	print STDERR "[aoc] $year day $day part $part: $status\n";

	return;
}

1;
