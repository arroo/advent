package AOC::2019::17::Solve;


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
			print $grid->{"$x,$y"} // '?';
		}

		print "\n";
	}
}

sub partOne {
	my ($lines) = @_;

	my ($pc, $rb) = (0, 0);
	(my $output, $pc, $rb) = run($lines, [], $pc, $rb);

	my ($x, $y) = (0, 0);
	my %grid;
	for my $code (map {chr} @$output) {
		#print $code;

		if ($code eq "\n") {
			$y++;
			$x = 0;
			next;
		}

		$grid{"$x,$y"} = $code;
		$x++;
	}

	draw(\%grid);
	my @intersections;
	my $total = 0;
	for my $k (keys %grid) {
		next unless ($grid{$k} eq '#');

		my ($x, $y) = split /,/, $k;
		# every intersection has # surrounding it, so search for those
		my @neighbours = (
			[$x-1,$y],
			[$x,$y-1],
			[$x+1,$y],
			[$x,$y+1],
		);

		my $scaff = 0;
		for my $n (@neighbours) {
			my $K = join(',', @$n);

			$scaff++ if (($grid{$K} // '') eq '#');
		}

		next unless ($scaff == 4);

		push @intersections, $k;
		$total += $x*$y;
	}

	for my $k (@intersections) {
		$grid{$k} = 'O';
	}

	draw(\%grid);

	# 1968 too low
	return '';

	return Dumper($total, $pc, $rb);
}

sub partTwo {
	my ($lines) = @_;

	my ($pc, $rb) = (0, 0);
	(my $output, $pc, $rb) = run($lines, [], $pc, $rb);

	my ($x, $y) = (0, 0);
	my %grid;
	for my $code (map {chr} @$output) {
		#print $code;

		if ($code eq "\n") {
			$y++;
			$x = 0;
			next;
		}

		$grid{"$x,$y"} = $code;
		$x++;
	}

	draw(\%grid);
	my @intersections;
	my $total = 0;
	for my $k (keys %grid) {
		next unless ($grid{$k} eq '#');

		my ($x, $y) = split /,/, $k;
		# every intersection has # surrounding it, so search for those
		my @neighbours = (
			[$x-1,$y],
			[$x,$y-1],
			[$x+1,$y],
			[$x,$y+1],
		);

		my $scaff = 0;
		for my $n (@neighbours) {
			my $K = join(',', @$n);

			$scaff++ if (($grid{$K} // '') eq '#');
		}

		next unless ($scaff == 4);

		push @intersections, $k;
		$total += $x*$y;
	}

	for my $k (@intersections) {
		$grid{$k} = 'O';
	}

	draw(\%grid);

	for my $k (keys %grid) {
		my $v = $grid{$k};
	
		if ($v eq '#') {
			$grid{$k} = 1;
		} elsif ($v eq 'O') {
			$grid{$k} = 2;
		} elsif ($v eq '.') {
			delete $grid{$k};
		}
	}

	draw(\%grid);

	# 1968 too low
	return '';

	return Dumper($total, $pc, $rb);
}

1;
