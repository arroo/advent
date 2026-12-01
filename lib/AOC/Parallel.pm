package AOC::Parallel;

use strict;
use warnings;

# threads are only loaded by solutions that use this module
use threads;

require Exporter;

use AOC::Utils qw(reduce);

our @ISA = qw(Exporter);
our %EXPORT_TAGS = (
	'all' => [qw(
		parallelProcess
		parallelReduce
	)],
);
our @EXPORT_OK = (@{$EXPORT_TAGS{'all'}});

sub cpuCount {
	open(my $fh, '<', '/proc/cpuinfo') or return 4;
	my $count = grep { /^processor\s*:/ } <$fh>;
	close $fh;

	return $count > 0 ? $count : 4;
}

# run $fn->($item, $i) for each item of @$arr in its own thread, with at most $max
# threads running at once (default: number of CPUs)
# returns an array ref of the results, in the same order as @$arr
# $fn is called in scalar context; return a ref to pass back several values
sub parallelProcess {
	my ($arr, $fn, $max) = @_;

	$max //= cpuCount();
	die "parallelProcess: max must be at least 1\n" if $max < 1;

	my @out;
	my @running;
	my $failure;

	my $joinOldest = sub {
		my ($i, $thread) = @{shift @running};

		$out[$i] = $thread->join();

		my $err = $thread->error();
		if (defined $err) {
			$failure //= "parallelProcess: item $i failed: $err";
		}
	};

	for my $i (0 .. $#$arr) {
		$joinOldest->() if scalar @running >= $max;
		last if defined $failure;

		push @running, [$i, threads->create({'context' => 'scalar'}, $fn, $arr->[$i], $i)];
	}

	# always join everything started so no threads are left behind
	$joinOldest->() while @running;

	die $failure if defined $failure;

	return \@out;
}

# parallel version of AOC::Utils::reduceFn: $fn->($item, $i) runs in threads,
# then $cb->($acc, $result, $i, $results) folds the results in order
sub parallelReduce {
	my ($fn, $cb, $arr, $init, $max) = @_;

	return reduce($cb, parallelProcess($arr, $fn, $max), $init);
}

1;
