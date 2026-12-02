package AOC::2019::11::Solve;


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

sub paint {
	my ($lines, $seen) = @_;

	my $pc = 0;
	my $relativeBase = 0;
	my ($facing, $x, $y) = ('^', 0, 0);

	do {
		(my $output, $pc, $relativeBase) = run($lines, [$seen->{"$x,$y"}//0], $pc, $relativeBase);


		#paint panel
		$seen->{"$x,$y"} = $output->[0];

		# turn left
		if ($output->[1] == 0) {
			if ($facing eq '^') {
				$facing = '<';
			} elsif ($facing eq '<') {
				$facing = 'v';
			} elsif ($facing eq 'v') {
				$facing = '>';
			} elsif ($facing eq '>') {
				$facing = '^';
			} else {
				die "$facing\n";
			}

		# turn right
		} elsif ($output->[1] == 1) {
			if ($facing eq '^') {
				$facing = '>';
			} elsif ($facing eq '>') {
				$facing = 'v';
			} elsif ($facing eq 'v') {
				$facing = '<';
			} elsif ($facing eq '<') {
				$facing = '^';
			} else {
				die "$facing\n";
			}
		}

		# move forward
		if ($facing eq '<') {
			$x--;
		} elsif ($facing eq '^') {
			$y--;
		} elsif ($facing eq '>') {
			$x++;
		} elsif ($facing eq 'v') {
			$y++;
		} else {
			die "$facing\n";
		}

	} while ($pc != $HALT);

	#print Dumper($output, $pc, $relativeBase);

	return;
}

sub partOne {
	my ($lines) = @_;

	my %canvas;
	paint($lines, \%canvas);

	return scalar keys %canvas;
}

sub partTwo {
	my ($lines) = @_;

	my %canvas = ('0,0' => 1);
	paint($lines, \%canvas);

	my ($minX, $minY);
	my ($maxX, $maxY);
	for my $key (keys %canvas) {
		my ($x, $y) = split /,/, $key;
		$minX = (not defined $minX or $x < $minX) ? $x : $minX;
		$maxX = (not defined $maxX or $x > $maxX) ? $x : $maxX;
		$minY = (not defined $minY or $y < $minY) ? $y : $minY;
		$maxY = (not defined $maxY or $y > $maxY) ? $y : $maxY;
	}

	for my $y ($minY .. $maxY) {
		for my $x ($minX .. $maxX) {
			if (defined $canvas{"$x,$y"} and $canvas{"$x,$y"} == 1) {
				print "#";
			} else {
				print ".";
			}
		}

		print "\n";
	}

	return '';
}

1;
