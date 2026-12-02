package AOC::2019::02::Solve;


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
	'99' => sub {return -1},
);

my $Debug = 1;

sub debug {
	return unless ($Debug);

	print @_;
}

sub OpCodeAdd {
	my ($pc, $arr) = @_;

	my ($src1, $src2, $dst) = ($arr->[$pc+1], $arr->[$pc+2], $arr->[$pc+3]);
	my $val = $arr->[$src1] + $arr->[$src2];

	debug("\$arr[$dst] = \$arr[$src1] + \$arr[$src2] ($arr->[$src1] + $arr->[$src2] = $val)\n");
	$arr->[$dst] = $val;

	return $pc + 4;
}

sub OpCodeMult {
	my ($pc, $arr) = @_;


	my ($src1, $src2, $dst) = ($arr->[$pc+1], $arr->[$pc+2], $arr->[$pc+3]);
	my $val = $arr->[$src1] * $arr->[$src2];

	debug("\$arr[$dst] = \$arr[$src1] * \$arr[$src2] ($arr->[$src1] * $arr->[$src2] = $val)\n");
	$arr->[$dst] = $val;

	return $pc + 4;
}

sub run {
	my ($arr) = @_;

	for (my $pc = 0; 0 <= $pc and $pc <= $#$arr;) {
		my $op = $opCodes{$arr->[$pc]};
		die "unknown op code $arr->[$pc] and $pc\n" unless (defined $op);

		$pc = $op->($pc, $arr);
	}

	return;
}

sub parse {
	my ($lines) = @_;

	return [split /,/, $lines->[0]];
}

sub partOne {
	my ($lines) = @_;

	my @arr = @$lines;

	$arr[1] = 12;
	$arr[2] = 2;

	run(\@arr);

	return $arr[0];
}

sub partTwo {
	my ($lines) = @_;

	$Debug = 0;

	for (my $noun = 0; 1; $noun++) {
		for (my $verb = 0; $verb < 100; $verb++) {

			my @arr = @$lines;

			$arr[1] = $noun;
			$arr[2] = $verb;

			run(\@arr);

			# magic number
			if ($arr[0] == 19690720) {
				return 100 * $noun + $verb;
			}
		}
	}
}

1;
