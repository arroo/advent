package AOC::2019::05::Solve;


use warnings;
use strict;

require Exporter;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

use feature qw(switch);
use POSIX;

use AOC::Base qw(:all);
use AOC::Math qw(:all);
use AOC::Utils qw(:all);

use Data::Dumper;
$Data::Dumper::Sortkeys = 1;

my %opCodes = (
	'1' => \&OpCodeAdd,
	'2' => \&OpCodeMult,
	'3' => \&OpCodeInput,
	'4' => \&OpCodeOutput,
	'5' => \&OpCodeJumpIfTrue,
	'6' => \&OpCodeJumpIfFalse,
	'7' => \&OpCodeLessThan,
	'8' => \&OpCodeEquals,
	'99' => sub {return -1},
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

sub reference {
	my ($ptr, $arr) = @_;

	return $arr->[$ptr];
}

sub parseOpMode {
	my ($opcode) = @_;

	my $code = $opcode % 100;

	my $modes = sprintf("%03d", int($opcode/100));

	my $Cmode = substr($modes, 2, 1);
	my $Bmode = substr($modes, 1, 1);
	my $Amode = substr($modes, 0, 1);

	return $code,
		($Cmode ? \&immediate : \&reference),
		($Bmode ? \&immediate : \&reference),
		($Amode ? \&immediate : \&reference);
}

sub OpCodeAdd {
	my ($pc, $modes, $arr) = @_;

	my $op1 = $modes->[0]->($arr->[$pc+1], $arr);
	my $op2 = $modes->[1]->($arr->[$pc+2], $arr);
	my $dst = $arr->[$pc+3];

	print "$pc $arr->[$pc] $arr->[$pc+1] $arr->[$pc+2] $arr->[$pc+3]\n";
	print "$op1 $op2 $dst\n";

	my $val = $op1 + $op2;

	$arr->[$dst] = $val;

	return $pc + 4;
}

sub OpCodeMult {
	my ($pc, $modes, $arr) = @_;

	my $op1 = $modes->[0]->($arr->[$pc+1], $arr);
	my $op2 = $modes->[1]->($arr->[$pc+2], $arr);
	my $dst  = $arr->[$pc+3];

	print "$pc $arr->[$pc] $arr->[$pc+1] $arr->[$pc+2] $arr->[$pc+3]\n";
	print "$op1 $op2 $dst\n";

	my $val = $op1 * $op2;

	$arr->[$dst] = $val;

	return $pc + 4;
}

sub OpCodeInput {
	my ($pc, $modes, $arr, $input) = @_;

	my $dst = $arr->[$pc+1];
	my $val = $input->();

	$arr->[$dst] = $val;

	return $pc + 2;
}

sub OpCodeOutput {
	my ($pc, $modes, $arr, undef, $output) = @_;

	my $op1 = $modes->[0]->($arr->[$pc+1], $arr);
	$output->($op1);

	return $pc + 2;
}

sub OpCodeJumpIfTrue {
	my ($pc, $modes, $arr) = @_;

	my $op1 = $modes->[0]->($arr->[$pc+1], $arr);
	my $op2 = $modes->[1]->($arr->[$pc+2], $arr);

	if ($op1 != 0) {
		return $op2;
	}

	return $pc + 3;
}

sub OpCodeJumpIfFalse {
	my ($pc, $modes, $arr) = @_;

	my $op1 = $modes->[0]->($arr->[$pc+1], $arr);
	my $op2 = $modes->[1]->($arr->[$pc+2], $arr);

	if ($op1 == 0) {
		return $op2;
	}

	return $pc + 3;
}

sub OpCodeLessThan {
	my ($pc, $modes, $arr) = @_;

	my $op1 = $modes->[0]->($arr->[$pc+1], $arr);
	my $op2 = $modes->[1]->($arr->[$pc+2], $arr);
	my $dst = $arr->[$pc+3];

	$arr->[$dst] = $op1 < $op2 ? 1 : 0;

	return $pc + 4;
}

sub OpCodeEquals {
	my ($pc, $modes, $arr) = @_;

	my $op1 = $modes->[0]->($arr->[$pc+1], $arr);
	my $op2 = $modes->[1]->($arr->[$pc+2], $arr);
	my $dst = $arr->[$pc+3];

	$arr->[$dst] = $op1 == $op2 ? 1 : 0;

	return $pc + 4;
}

sub run {
	my ($arr, $input) = @_;

	my @input = @$input;
	my @output;
	for (my $pc = 0; 0 <= $pc and $pc <= $#$arr;) {

		my $opcode = $arr->[$pc];
		my ($code, @modes) = parseOpMode($opcode);

		my $op = $opCodes{$code};

		die "unknown op code $arr->[$pc] at $pc\n" unless (defined $op);

		$pc = $op->(
			$pc,
			\@modes,
			$arr,
			sub { return shift @input; },
			sub { push @output, @_; },
		);
	}

	return \@output;
}

sub parse {
	my ($lines) = @_;

	return [split /,/, $lines->[0]];
}

sub partOne {
	my ($lines) = @_;

	my @arr = @$lines;

	my @input = (1);

	my $output = run(\@arr, \@input);

	return $output->[-1];
}

sub partTwo {
	my ($lines) = @_;

	my @arr = @$lines;
	my @input = (5);

	my $output = run(\@arr, \@input);

	return Dumper($output);
}

1;
