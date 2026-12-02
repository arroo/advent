package AOC::2019::07::Solve;


use warnings;
use strict;

require Exporter;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

use feature qw(switch);
use Algorithm::Permute;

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

	debug("$pc $arr->[$pc] $arr->[$pc+1] $arr->[$pc+2] $arr->[$pc+3]\n");
	debug("$op1 $op2 $dst\n");

	my $val = $op1 + $op2;

	$arr->[$dst] = $val;

	return $pc + 4;
}

sub OpCodeMult {
	my ($pc, $modes, $arr) = @_;

	my $op1 = $modes->[0]->($arr->[$pc+1], $arr);
	my $op2 = $modes->[1]->($arr->[$pc+2], $arr);
	my $dst  = $arr->[$pc+3];

	debug("$pc $arr->[$pc] $arr->[$pc+1] $arr->[$pc+2] $arr->[$pc+3]\n");
	debug("$op1 $op2 $dst\n");

	my $val = $op1 * $op2;

	$arr->[$dst] = $val;

	return $pc + 4;
}

sub OpCodeInput {
	my ($pc, $modes, $arr, $input) = @_;

	my $dst = $arr->[$pc+1];
	my $val = $input->();

	return -2 unless (defined $val);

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
	my ($arr, $input, $pc) = @_;

	#my @input = @$input;
	my @output;
	for ($pc //= 0; 0 <= $pc and $pc <= $#$arr;) {

		my $opcode = $arr->[$pc];
		my ($code, @modes) = parseOpMode($opcode);

		my $op = $opCodes{$code};

		die "unknown op code $arr->[$pc] at $pc\n" unless (defined $op);

		my $old = $pc;
		$pc = $op->(
			$pc,
			\@modes,
			$arr,
			sub { return shift @$input; },
			sub { push @output, @_; },
		);

		if ($pc == -2) {
			$pc = $old;
			last;
		}
	}

	return \@output, $pc;
}

sub parse {
	my ($lines) = @_;

	return [map {int} split /,/, $lines->[0]];
}

sub partOne {
	my ($lines) = @_;

	my $max = 0;
	$Debug = 0;

	my @phases = 0 .. 4;
	my $p_iter = Algorithm::Permute->new(\@phases);
	while (my @p = $p_iter->next) {

		print join(', ', @p);
		print "\n";
		my $signal = 0;
		for my $amp (@p) {

			my @arr = @$lines;

			my @input = ($amp, $signal);

			print "\t($amp, $signal) -> ";

			my ($output, undef) = run(\@arr, \@input);

			$signal = $output->[-1];
			print "$signal\n";
		}

		$max = max($max, $signal);
	}

	return $max;
}

sub partTwo {
	my ($lines) = @_;

	$Debug = 0;
	my $max = 0;
	my @arr = @$lines;

	my @phases= 5 .. 9;
	my $p_iter = Algorithm::Permute->new(\@phases);
	while (my @p = $p_iter->next) {

		# set up N programs
		my @program;
		for my $i (0 .. $#p) {
			my @memory = @$lines;
			my @input = ($p[$i]);
			my $pc = 0;

			push @program, [
				\@memory,
				\@input,
				$pc,
			];
		}

		# first signal is 0
		push @{$program[0][1]}, 0;

		#print Dumper(\@program);
		#return 0;

		# run
		my $done;
		my $loops = 0;
		do {
			$loops++;

			my @outputs;

			for my $i (0 .. $#program) {

				my ($output, $pc) = run(@{$program[$i]});
				push @outputs, $output;

				$done = $pc == -1;
				$program[$i][2] = $pc;
			}

			# set up input for next round
			for my $i (0 .. $#program) {
				push @{$program[$i][1]}, @{$outputs[($i-1) % scalar(@program)]};
			}

			#print "after one iteration:\n";
			#print Dumper(\@program);
			#$done=1;
		} while (not $done);

		my $perm = join(', ', @p);
		#print "($perm) -> $program[0][1][0] ($loops)\n";

		$max = max($max, $program[0][1][0]);
		#last;
	}


	return $max;
}

1;
