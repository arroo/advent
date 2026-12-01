use strict;
use warnings;

use AOC::Parallel qw(parallelProcess parallelReduce);
use threads::shared;

use Test::More;

my $out = parallelProcess([1 .. 50], sub { my ($item, $i) = @_; select(undef, undef, undef, rand(0.01)); return $item * 10 + $i }, 4);
is_deeply($out, [map { $_ * 10 + $_ - 1 } 1 .. 50], 'results come back in input order');

my $running :shared = 0;
my $peak :shared = 0;
parallelProcess([1 .. 20], sub {
	{ lock($running); $running++; $peak = $running if $running > $peak; }
	select(undef, undef, undef, 0.02);
	{ lock($running); $running--; }
	return 1;
}, 3);
ok($peak <= 3, "never more than 3 threads at once (peak $peak)");

is(parallelReduce(sub { $_[0] ** 2 }, sub { $_[0] + $_[1] }, [1 .. 10], 0), 385, 'parallelReduce sums squares');

is_deeply(parallelProcess([], sub { 1 }), [], 'empty input');

{
	local $SIG{__WARN__} = sub {}; # threads warns when a thread dies
	eval { parallelProcess([1, 2, 3], sub { die "boom\n" if $_[0] == 2; return $_[0] }) };
	like($@, qr/item 1 failed: boom/, 'a dying thread is reported');
}

done_testing();
