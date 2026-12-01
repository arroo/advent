use strict;
use warnings;

use Test::More;

use AOC::Client qw(fetchInput checkSession submitAnswer);

# prove sets this; set it here too so the test also works when run directly
$ENV{'HARNESS_ACTIVE'} //= 1;

for my $base (undef, 'https://adventofcode.com', 'http://www.adventofcode.com:443', 'HTTPS://AdventOfCode.com/') {
	local $ENV{'AOC_BASE'} = $base;
	my $label = $base // 'the default server';

	for my $call (
		['fetchInput', sub { fetchInput(2015, 1, 'tok') }],
		['submitAnswer', sub { submitAnswer(2015, 1, 1, '42', 'tok') }],
		['checkSession', sub { checkSession('tok') }],
	) {
		my ($name, $fn) = @$call;
		eval { $fn->() };
		like($@, qr/^refusing to contact \S*adventofcode\.com\S* while tests are running/i, "$name refuses $label");
	}
}

# lookalike hosts are not the real server, so they are allowed through (and fail on their own)
{
	local $ENV{'AOC_BASE'} = 'http://127.0.0.1:9/adventofcode.com';
	my $result = checkSession('tok');
	is($result->{'status'}, 599, 'a local URL mentioning the name is not blocked');
}

done_testing();
