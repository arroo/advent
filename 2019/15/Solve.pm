package AOC::2019::15::Solve;


use warnings;
use strict;

require Exporter;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

use Time::HiRes qw(usleep);

use AOC::Base qw(:all);
use AOC::Math qw(:all);
use AOC::Utils qw(:all);

use Data::Dumper;
$Data::Dumper::Sortkeys = 1;

my $HALT = -1;
my $INPUT = -2;

my %opCodes = (
	'1' => \&OpCodeAdd,
	'2' => \&OpCodeMult,
	'3' => \&OpCodeInput,
	'4' => \&OpCodeOutput,
	'5' => \&OpCodeJumpIfTrue,
	'6' => \&OpCodeJumpIfFalse,
	'7' => \&OpCodeLessThan,
	'8' => \&OpCodeEquals,
	'9' => \&OpCodeAdjustRelativeBase,
	'99' => sub {return $HALT},
);

my $Debug = 1;

sub debug {
	return unless ($Debug);

	print @_;
}

sub immediate {
	my ($ptr, $arr) = @_;

	return $ptr;
}

sub relativeGen {
	my ($base) = @_;

	return sub {
		my ($ptr, $arr) = @_;

		return $base+$arr->[$ptr];
	};
}

sub parseOpMode {
	my ($opcode, $relativeBase) = @_;

	my $code = $opcode % 100;

	my $modes = sprintf("%03d", int($opcode/100));

	my $Cmode = substr($modes, 2, 1);
	my $Bmode = substr($modes, 1, 1);
	my $Amode = substr($modes, 0, 1);

	my @modes;
	for my $m (($Cmode, $Bmode, $Amode)) {
		if ($m == 0) {
			push @modes, relativeGen(0);
		} elsif ($m == 1) {
			push @modes, \&immediate;
		} elsif ($m == 2) {
			push @modes, relativeGen($relativeBase);
		} else {
			die "unknown mode for $opcode\n";
		}
	}

	return $code, @modes;
}

sub OpCodeAdd {
	my ($pc, $modes, $arr) = @_;

	my $op1 = $modes->[0]->($pc+1, $arr);
	my $op2 = $modes->[1]->($pc+2, $arr);
	my $dst = $modes->[2]->($pc+3, $arr);

	my $val = $arr->[$op1] + $arr->[$op2];

	#print "$arr->[$pc] $arr->[$pc+1] $arr->[$pc+2] $arr->[$pc+3] | \$arr[$op1] + \$arr[$op2] -> \$arr[$dst] ($arr->[$op1] + $arr->[$op2] = $val)";

	$arr->[$dst] = $val;

	return $pc + 4;
}

sub OpCodeMult {
	my ($pc, $modes, $arr) = @_;

	my $op1 = $modes->[0]->($pc+1, $arr);
	my $op2 = $modes->[1]->($pc+2, $arr);
	my $dst = $modes->[2]->($pc+3, $arr);

	my $val = $arr->[$op1] * $arr->[$op2];

	#print "$arr->[$pc] $arr->[$pc+1] $arr->[$pc+2] $arr->[$pc+3] | \$arr[$op1] + \$arr[$op2] -> \$arr[$dst] ($arr->[$op1] * $arr->[$op2] = $val)";
	$arr->[$dst] = $val;

	return $pc + 4;
}

sub OpCodeInput {
	my ($pc, $modes, $arr, $input) = @_;

	my $dst = $modes->[0]->($pc+1, $arr);
	my $val = $input->();

	return $INPUT unless (defined $val);

	$arr->[$dst] = $val;

	return $pc + 2;
}

sub OpCodeOutput {
	my ($pc, $modes, $arr, undef, $output, $relativeBaseRef) = @_;

	my $op1 = $modes->[0]->($pc+1, $arr);
	#print "$arr->[$pc] $arr->[$pc+1] | \$arr[$op1] ($arr->[$op1]) ($$relativeBaseRef)";
	$output->($arr->[$op1]);

	return $pc + 2;
}

sub OpCodeJumpIfTrue {
	my ($pc, $modes, $arr) = @_;

	my $op1 = $modes->[0]->($pc+1, $arr);
	my $op2 = $modes->[1]->($pc+2, $arr);

	if ($arr->[$op1] != 0) {
		return $arr->[$op2];
	}

	return $pc + 3;
}

sub OpCodeJumpIfFalse {
	my ($pc, $modes, $arr) = @_;

	my $op1 = $modes->[0]->($pc+1, $arr);
	my $op2 = $modes->[1]->($pc+2, $arr);

	if ($arr->[$op1] == 0) {
		return $arr->[$op2];
	}

	return $pc + 3;
}

sub OpCodeLessThan {
	my ($pc, $modes, $arr) = @_;

	my $op1 = $modes->[0]->($pc+1, $arr);
	my $op2 = $modes->[1]->($pc+2, $arr);
	my $dst = $modes->[2]->($pc+3, $arr);

	$arr->[$dst] = $arr->[$op1] < $arr->[$op2] ? 1 : 0;

	return $pc + 4;
}

sub OpCodeEquals {
	my ($pc, $modes, $arr) = @_;

	my $op1 = $modes->[0]->($pc+1, $arr);
	my $op2 = $modes->[1]->($pc+2, $arr);
	my $dst = $modes->[2]->($pc+3, $arr);

	$arr->[$dst] = $arr->[$op1] == $arr->[$op2] ? 1 : 0;

	return $pc + 4;
}

sub OpCodeAdjustRelativeBase {
	my ($pc, $modes, $arr, undef, undef, $relativeBaseRef) = @_;

	#print "$arr->[$pc] $arr->[$pc+1] ($$relativeBaseRef)";

	my $op1 = $modes->[0]->($pc+1, $arr);
	$$relativeBaseRef += $arr->[$op1];

	return $pc + 2;
}

sub run {
	my ($arr, $input, $pc, $relativeBase) = @_;

	#my @input = @$input;
	my @output;
	$relativeBase //= 0;
	for ($pc //= 0; 0 <= $pc and $pc <= $#$arr;) {

		my $opcode = $arr->[$pc];
		my ($code, @modes) = parseOpMode($opcode, $relativeBase);

		my $op = $opCodes{$code};

		#print "$pc: ";

		die "unknown op code $arr->[$pc] at $pc\n" unless (defined $op);

		my $old = $pc;
		$pc = $op->(
			$pc,
			\@modes,
			$arr,
			sub { return shift @$input; },
			sub { push @output, @_; },
			\$relativeBase,
		);

		#print "\n";
		if ($pc == -2) {
			$pc = $old;
			last;
		}
	}

	return \@output, $pc, $relativeBase;
}

sub parse {
	my ($lines) = @_;

	return [map {int} split /,/, $lines->[0]];
}

sub game {
	my ($lines) = @_;

	my $pc = 0;
	my $relativeBase = 0;

	my @output;

	do {
		(my $output, $pc, $relativeBase) = run($lines, [], $pc, $relativeBase);

		push @output, @$output;


	} while ($pc != $HALT);

	#print Dumper($output, $pc, $relativeBase);

	return \@output;
}

my %moves = (
	'north' => 1,
	'south' => 2,
	'east' => 3,
	'west' => 4,
);

my %statuses = (
	'0' => '#',
	'1' => ' ',
	'2' => 'O',
);

sub isWall {
	my ($grid, $x, $y, $move) = @_;

	# move in the proposed direction then check if that's a wall
	if ($move eq 'north') {
		$y--;
	} elsif ($move eq 'south') {
		$y++;
	} elsif ($move eq 'east') {
		$x++;
	} elsif ($move eq 'west') {
		$x--;
	}

	my $tile = $grid->{"$x,$y"} // ' ';

	return $tile eq '#';
}

sub draw {
	my ($grid, $dX, $dY) = @_;

	$dX //= 0;
	$dY //= 0;

	my ($minX, $minY);
	my ($maxX, $maxY);
	for my $key (keys %$grid) {
		my ($x, $y) = split /,/, $key;
		$minX = (not defined $minX or $x < $minX) ? $x : $minX;
		$maxX = (not defined $maxX or $x > $maxX) ? $x : $maxX;
		$minY = (not defined $minY or $y < $minY) ? $y : $minY;
		$maxY = (not defined $maxY or $y > $maxY) ? $y : $maxY;
	}

	print "\033[2J";    #clear the screen
	print "\033[0;0H"; #jump to 0,0

	for my $y ($minY .. $maxY) {
		for my $x ($minX .. $maxX) {
			if ($x == 0 and $y == 0) {
				print 'S';
			} elsif($x == $dX and $y == $dY) {
				print 'D';
			} elsif (not defined $grid->{"$x,$y"}) {
				print '.';
			} elsif (defined $statuses{$grid->{"$x,$y"}}) {
				print $statuses{$grid->{"$x,$y"}};
			} else {
				print $grid->{"$x,$y"};
			}
		}

		print "\n";
	}
}

sub solveOne1 {
	my ($lines) = @_;

	my ($pc, $relativeBase) = (0, 0);

	my ($x, $y) = (0, 0);
	my %grid = ("$x,$y" => $statuses{'1'}); # we know we are in a valid spot

	my $move = 'north'; # random move to start
	my $moves = 0;
	my @moves = keys %moves;
	my $found = 0;

	my @lines = @$lines;

	while ($pc != $HALT) {

		(my $output, $pc, $relativeBase) = run(\@lines, [$moves{$move}], $pc, $relativeBase);

		my $status = $output->[0];
		#print "($x, $y) -> $move = '$status'\n";

		# assign status to grid square
		my ($nextX, $nextY) = ($x, $y);
		if ($move eq 'north') {
			$nextY--;
		} elsif ($move eq 'south') {
			$nextY++;
		} elsif ($move eq 'east') {
			$nextX++;
		} elsif ($move eq 'west') {
			$nextX--;
		}

		$grid{"$nextX,$nextY"} = $statuses{$status};

		if ($status != 0) { # position has changed in the direction it went
			if ($move eq 'north') {
				$y--;
			} elsif ($move eq 'south') {
				$y++;
			} elsif ($move eq 'east') {
				$x++;
			} elsif ($move eq 'west') {
				$x--;
			}
		}

		# me am smrt
		if ($status == 2) {
			
		}

		do {
			$move = $moves[int(rand(scalar @moves))];
		} while (isWall(\%grid, $x, $y, $move));
		draw(\%grid, $x, $y);
	}

	draw(\%grid);

	return 0;
}

sub partOne {
	my ($lines) = @_;

	my @queue = ([0, 0, 0, [@$lines], 0, 0]);
	my %grid = ('0,0' => 1);

	while (scalar @queue) {
		my ($steps, $x, $y, $memory, $pc, $rb) = @{shift @queue};

		draw(\%grid, $x, $y);

		if (defined $grid{"$x,$y"}) {
			if ($grid{"$x,$y"} eq '2') {
				return $steps;
			}

			#next;
		}

		for my $move (1 .. 4) {
			my ($nX, $nY) = ($x, $y);
			if ($move == 1) {
				$nY--;
			} elsif ($move == 2) {
				$nY++;
			} elsif ($move == 3) {
				$nX--;
			} elsif ($move == 4) {
				$nX++;
			}

			next if (defined $grid{"$nX,$nY"});

			my @memory = @$memory;
			my ($output, $cPC, $cRB) = run(\@memory, [$move], $pc, $rb);
			my $status = $output->[0];

			$grid{"$nX,$nY"} = $status;
			next if ($status == 0); # hit a wall

			push @queue, [$steps+1, $nX, $nY, \@memory, $cPC, $cRB];
		}

	}
}

sub partTwo {
	my ($lines) = @_;

	my @queue = ([0, 0, 0, [@$lines], 0, 0]);
	my %grid = ('0,0' => 1);

	my @winner;

	while (scalar @queue) {
		my $here = shift @queue;
		my ($steps, $x, $y, $memory, $pc, $rb) = @$here;

		draw(\%grid, $x, $y);
		usleep(100_000);

		if (defined $grid{"$x,$y"}) {
			if ($grid{"$x,$y"} eq '2') {
				@winner = ($memory, $pc, $rb);
				%grid=('0,0'=>1);
				last;
			}
		}

		for my $move (1 .. 4) {
			my ($nX, $nY) = ($x, $y);
			if ($move == 1) {
				$nY--;
			} elsif ($move == 2) {
				$nY++;
			} elsif ($move == 3) {
				$nX--;
			} elsif ($move == 4) {
				$nX++;
			}

			next if (defined $grid{"$nX,$nY"});

			my @memory = @$memory;
			my ($output, $cPC, $cRB) = run(\@memory, [$move], $pc, $rb);
			my $status = $output->[0];

			$grid{"$nX,$nY"} = $status;
			next if ($status == 0); # hit a wall

			push @queue, [$steps+1, $nX, $nY, \@memory, $cPC, $cRB];
		}

	}

	my $max = 0;
	@queue = ([0, 0, 0, @winner]);
	while (scalar @queue) {
		my ($steps, $x, $y, $memory, $pc, $rb) = @{shift @queue};

		$max = max($max, $steps);

		draw(\%grid, $x, $y);
		usleep(100_000);

		for my $move (1 .. 4) {
			my ($nX, $nY) = ($x, $y);
			if ($move == 1) {
				$nY--;
			} elsif ($move == 2) {
				$nY++;
			} elsif ($move == 3) {
				$nX--;
			} elsif ($move == 4) {
				$nX++;
			}

			next if (defined $grid{"$nX,$nY"});

			my @memory = @$memory;
			my ($output, $cPC, $cRB) = run(\@memory, [$move], $pc, $rb);
			my $status = $output->[0];

			$grid{"$nX,$nY"} = $status;
			next if ($status == 0); # hit a wall

			push @queue, [$steps+1, $nX, $nY, \@memory, $cPC, $cRB];
		}
	}

	return $max;
}

1;
