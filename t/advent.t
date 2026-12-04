use strict;
use warnings;

use Test::More;

use Cwd qw(abs_path);
use File::Temp qw(tempdir);
use IO::Socket::INET;

# a throwaway repo: advent.pl, lib, one 2025 day module, its own database and session
my $tmp = tempdir(CLEANUP => 1);
my $repo = abs_path('.');

system('cp', "$repo/advent.pl", "$tmp/advent.pl") == 0 or die;
symlink("$repo/lib", "$tmp/lib") or die $!;
system('mkdir', '-p', "$tmp/2025/01") == 0 or die;

open(my $fh, '>', "$tmp/2025/01/Solve.pm") or die $!;
print $fh <<'PERL';
package AOC::2025::01::Solve;
use strict;
use warnings;
sub partOne { my ($lines) = @_; my $sum = 0; $sum += $_ for @$lines; @$lines = (); return $sum }
sub partTwo { my ($lines) = @_; die "input was modified by part 1\n" if scalar @$lines != 2; return $ENV{'PART_TWO'} }
1;
PERL
close $fh;

open($fh, '>', "$tmp/.aoc") or die $!;
print $fh "session=tok\n";
close $fh;

$ENV{'HOME'} = $tmp;
$ENV{'AOC_DB'} = "$tmp/aoc.sqlite";

# fake adventofcode.com: serves day 1's input and answers submissions by level/answer
my $server = IO::Socket::INET->new('LocalAddr' => '127.0.0.1', 'LocalPort' => 0, 'Listen' => 5, 'ReuseAddr' => 1) or die $!;
$ENV{'AOC_BASE'} = 'http://127.0.0.1:' . $server->sockport();

my $page = sub { "<html><article><p>$_[0]</p></article></html>" };
my %answers = (
	'answer=7&level=1'   => "That's the right answer! You are one gold star closer.",
	'answer=100&level=2' => "That's not the right answer; your answer is too high. Please wait one minute before trying again.",
	'answer=50&level=2'  => "You gave an answer too recently; you have to wait after submitting an answer before trying again. You have 30s left to wait.",
);

my $pid = fork() // die $!;
if (!$pid) {
	my %seen;
	while (my $client = $server->accept()) {
		my $req = '';
		while (my $line = <$client>) {
			$req .= $line;
			last if $line eq "\r\n";
		}
		my ($len) = ($req =~ /^Content-Length:\s*(\d+)/mi);
		my $body = '';
		read($client, $body, $len) if defined $len;

		my ($status, $content) = (500, 'unexpected');
		my ($cookie) = ($req =~ /^Cookie: session=(\S+)\r$/m);
		if ($req =~ m{^GET /2015/day/1/input}) {
			# two accounts: tok and cafe; anything else is logged out
			($status, $content) =
				$cookie eq 'tok'  ? (200, "(())\n") :
				$cookie eq 'cafe' ? (200, ")(\n") :
				(400, "Puzzle inputs differ by user.  Please log in to get your puzzle input.\n");
		} elsif ($req =~ m{^GET /2025/day/1/input}) {
			($status, $content) = (200, "3\n4\n");
		} elsif ($req =~ m{^GET /2025/day/1 }) {
			# part 2 only shows up for a logged-in session
			($status, $content) = (200, $cookie eq 'tok' ? "<main>part 1 part 2</main>\n" : "<main>part 1</main>\n");
		} elsif ($req =~ m{^POST /2025/day/1/answer} && exists $answers{$body}) {
			# the second "too recently" for 50 turns into a correct answer
			my $reply = $body eq 'answer=50&level=2' && $seen{$body}++ ? "That's the right answer!" : $answers{$body};
			($status, $content) = (200, $page->($reply));
		} elsif ($req =~ m{^POST /2025/day/2/answer} && $body eq 'answer=HELLO&level=1') {
			($status, $content) = (200, $page->("That's the right answer!"));
		}

		open(my $log, '>>', "$tmp/posts") or die;
		print $log "$body\n" if $req =~ /^POST/;
		close $log;

		open($log, '>>', "$tmp/gets") or die;
		print $log "$1\n" if $req =~ m{^GET (\S+)};
		close $log;

		print $client "HTTP/1.1 $status X\r\nContent-Length: " . length($content) . "\r\nConnection: close\r\n\r\n$content";
		close $client;
	}
	exit 0;
}

my $run = sub {
	my ($env, @args) = @_;
	local @ENV{keys %$env} = values %$env;
	return scalar `perl $tmp/advent.pl run @args < /dev/null 2>&1`;
};
my $posts = sub { open(my $f, '<', "$tmp/posts") or return 0; my @l = <$f>; return scalar @l };
my $gets = sub { open(my $f, '<', "$tmp/gets") or return 0; my @l = <$f>; return scalar @l };
my $fetch = sub { return scalar `perl $tmp/advent.pl fetch @_ < /dev/null 2>&1` };

is($run->({}, '2025 1 --no-submit'),
	"2025/01 part 1: 7 (new answer, not submitted (--no-submit))\n2025/01 part 2: no answer\n",
	'--no-submit records but does not submit; undef answers are skipped');
is($posts->(), 0, 'nothing posted');

is($run->({}, '2025 1 1'), "2025/01 part 1: 7 (seen before (run 2), submitted: correct)\n", 'unsolved part is submitted');
is($run->({}, '2025 1 1'), "2025/01 part 1: 7 (seen before, already solved (7))\n", 'solved part is not submitted again');
is($posts->(), 1, 'one post so far');

is($run->({'PART_TWO' => 100}, '2025 1 2'), "2025/01 part 2: 100 (new answer, submitted: too_high, wait 60s)\n", 'wrong answer and its cooldown reported');
like($run->({'PART_TWO' => 200}, '2025 1 2'), qr/^2025\/01 part 2: 200 \(new answer, cooling down until \S+\)$/, 'cooldown blocks the next submission');

my $sql = sub { system('perl', "-I$repo/lib", '-MAOC::DB=connectDB', '-e', 'connectDB()->do($ARGV[0])', $_[0]) == 0 or die };
$sql->(q|UPDATE attempts SET wait_until = '2000-01-01T00:00:00Z'|);

is($run->({'PART_TWO' => 200}, '2025 1 2'), "2025/01 part 2: 200 (seen before (run 2), too high (must be below 100))\n", 'known upper bound blocks a higher answer');
is($run->({'PART_TWO' => 100}, '2025 1 2'), "2025/01 part 2: 100 (seen before (run 2), already submitted (too_high))\n", 'same wrong answer is not resubmitted');
is($posts->(), 2, 'still only two posts');

is($run->({'PART_TWO' => 50}, '2025 1 2'), "2025/01 part 2: 50 (new answer, submitted: wait, wait 30s)\n", 'too-recent reply reported');
$sql->(q|UPDATE attempts SET wait_until = '2000-01-01T00:00:00Z'|);
is($run->({'PART_TWO' => 50}, '2025 1 2'), "2025/01 part 2: 50 (seen before (run 2), submitted: correct)\n", 'an answer that got a wait reply is retried');
is($run->({'PART_TWO' => 50}, '2025'), "2025/01 part 1: 7 (seen before, already solved (7))\n2025/01 part 2: 50 (seen before, already solved (50))\n", 'year run covers every day module');
is($posts->(), 4, 'four posts in total');

like($run->({}, '2025 2'), qr/^2025\/02\/Solve\.pm doesn't exist; create it with: \S+ setup 2025$/, 'missing day module reported');
like($run->({}, '2025 1 3'), qr/^part must be 1 or 2$/, 'bad part rejected');

# piped input (e.g. a sample) is solved but never recorded, submitted or downloaded
{
	open(my $s, '>', "$tmp/sample") or die;
	print $s "10\n20\n";
	close $s;

	my $attempts = sub { scalar `perl -I$repo/lib -MAOC::DB=connectDB -e 'print scalar(connectDB()->selectrow_array(q|SELECT COUNT(*) FROM attempts|))'` };
	my ($attemptsBefore, $postsBefore, $getsBefore) = ($attempts->(), $posts->(), $gets->());

	is(scalar `PART_TWO=999 perl $tmp/advent.pl run 2025 1 < $tmp/sample 2>&1`,
		"2025/01 part 1: 30 (piped input: not recorded or submitted)\n2025/01 part 2: 999 (piped input: not recorded or submitted)\n",
		'redirected sample solved without recording');
	is(scalar `cat $tmp/sample | perl $tmp/advent.pl run 2025 1 1 2>&1`,
		"2025/01 part 1: 30 (piped input: not recorded or submitted)\n",
		'piped sample solved for one part');
	is($attempts->(), $attemptsBefore, 'piped answers not recorded');
	is($posts->(), $postsBefore, 'piped answers not submitted');
	is($gets->(), $getsBefore, 'nothing downloaded for piped input');

	# a second day module, so the year covers several days
	system('mkdir', '-p', "$tmp/2025/02") == 0 or die;
	open($s, '>', "$tmp/2025/02/Solve.pm") or die;
	print $s "package AOC::2025::02::Solve;\nsub partOne { 1 }\nsub partTwo { 2 }\n1;\n";
	close $s;
	like(scalar `perl $tmp/advent.pl run 2025 < $tmp/sample 2>&1`, qr/^piped input needs a single day: /, 'piped input with several days rejected');
	system('rm', '-r', "$tmp/2025/02") == 0 or die;
	open($s, '>', "$tmp/empty") or die;
	close $s;
	like(scalar `perl $tmp/advent.pl run 2025 1 < $tmp/empty 2>&1`, qr/^no input on stdin$/, 'empty piped input rejected');
}

# fetch
is($gets->(), 1, 'run downloaded the input once');
is($fetch->('2025 1'), "2025/01: already stored\n", 'stored input is not downloaded again');
is(scalar `perl $tmp/advent.pl fetch 2025 1 --force < /dev/null 2>/dev/null`, "3\n4\n", '--force downloads it again and prints it as is');
is($gets->(), 2, 'one more download');
is($fetch->('2025 1 --force'), "2025/01: stored, 4 bytes\n3\n4\n", 'status line on stderr');
is($gets->(), 3, 'one more download');
like($fetch->('2025 2'), qr/^fetching 2025 day 2 input failed: HTTP 500: unexpected$/, 'download failure reported');
my $nextYear = (gmtime)[5] + 1901;
like($fetch->("$nextYear 1"), qr/^$nextYear\/01: not unlocked yet$/, 'locked day skipped');
is($gets->(), 4, 'locked day not requested');
like($fetch->('2025 13'), qr/^day must be between 1 and 12$/, 'day outside the year rejected');

# input
is(scalar `perl $tmp/advent.pl input 2025 1 < /dev/null 2>&1`, "3\n4\n", 'stored input printed as is');
is($gets->(), 4, 'stored input not downloaded');
like(scalar `perl $tmp/advent.pl input 2025 < /dev/null 2>&1`, qr/^usage: \S+ input \[YEAR DAY\]$/, 'one argument rejected');
like(scalar `perl $tmp/advent.pl input $nextYear 1 < /dev/null 2>&1`, qr/^$nextYear\/01 is not unlocked yet$/, 'locked day rejected');

# problem: always downloaded, so a page saved before part 2 unlocked is replaced
{
	my $saved = sub { open(my $f, '<', "$tmp/2025/01/problem.html") or return undef; local $/; return scalar <$f> };
	open(my $p, '>', "$tmp/2025/01/problem.html") or die;
	print $p "<main>part 1</main>\n";
	close $p;

	is(scalar `perl $tmp/advent.pl problem 2025 1 < /dev/null 2>&1`, "saved 2025/01/problem.html\n", 'puzzle page saved');
	is($saved->(), "<main>part 1 part 2</main>\n", 'earlier copy replaced, fetched with the session');
	is($gets->(), 5, 'puzzle page downloaded');

	is(scalar `perl $tmp/advent.pl problem 2025 3 < /dev/null 2>&1`, "fetching 2025 day 3 puzzle failed: HTTP 500: unexpected\n", 'download failure reported');
	ok(!-e "$tmp/2025/03", 'nothing created on failure');
}

# submit: answers come from stdin
my $submit = sub {
	my ($stdin, @args) = @_;
	open(my $in, '>', "$tmp/stdin") or die;
	print $in $stdin;
	close $in;
	return scalar `perl $tmp/advent.pl submit @args < $tmp/stdin 2>&1`;
};

my $postsBefore = $posts->();
is($submit->("\n  HELLO  \n\n", '2025 2 1'), "2025/02 part 1: HELLO (new answer, submitted: correct)\n", 'piped answer trimmed, recorded and submitted');
is($submit->("HELLO\n", '2025 2 1'), "2025/02 part 1: HELLO (seen before, already solved (HELLO))\n", 'solved part not resubmitted');
is($submit->("7\n", '2025 1 1'), "2025/01 part 1: 7 (seen before, already solved (7))\n", 'answers from run count as solved');

my $runsOf = sub { scalar `perl -I$repo/lib -MAOC::DB=connectDB -e 'print scalar(connectDB()->selectrow_array(q|SELECT runs FROM attempts WHERE year = 2025 AND day = ? AND part = ? AND answer = ?|, undef, \@ARGV))' @_` };
is($runsOf->(1, 1, 7), 2, 'correct answer kept the run count it was confirmed on');
is($runsOf->(2, 1, 'HELLO'), 1, 'correct answer from submit kept its run count');
is($posts->(), $postsBefore + 1, 'one submission');

like($submit->("\n \n", '2025 2 2'), qr/^no answer given$/, 'blank input rejected');
like($submit->("A\nB\n", '2025 2 2'), qr/^the answer must be a single line, got 2$/, 'multi-line input rejected');
like($submit->("1\n", '2025 2'), qr/^usage: \S+ submit \[YEAR DAY\] PART$/, 'two arguments rejected');
like($submit->("1\n", "$nextYear 1 1"), qr/^$nextYear\/01 is not unlocked yet$/, 'locked day rejected');
is($posts->(), $postsBefore + 1, 'rejected input never submitted');

# session
my $session = sub { return scalar `perl $tmp/advent.pl session @_ < /dev/null 2>&1` };
my $storedSession = sub { return scalar `perl -I$repo/lib -MAOC::DB=connectDB,session -e 'print session(connectDB())'` };
my $aocFile = sub { open(my $f, '<', "$tmp/.aoc") or die; local $/; return scalar <$f> };

is($session->(), "session ...tok is valid\nno stored 2015 day 1 input to compare accounts with\n", 'valid session, nothing to compare');
$fetch->('2015 1');
is($session->(), "session ...tok is valid\nsame account as the stored inputs\n", 'valid session, same account');

like($session->('--set=bad1'), qr/^session \.\.\.bad1 is not valid: HTTP 400: Puzzle inputs differ by user\./, 'invalid key reported');
is($storedSession->(), 'tok', 'invalid key not stored');
is($aocFile->(), "session=tok\n", '~/.aoc untouched by an invalid key');

like($session->('--set=zz'), qr/^the session key should be hex digits$/, 'non-hex key rejected');
like($session->('--set='), qr/^Option set requires an argument\nusage: /, 'empty key rejected');
like($session->("'--set= '"), qr/^the session key is empty$/, 'blank key rejected');
like($session->('extra'), qr/^usage: /, 'stray argument rejected');

is($session->('--set=session=cafe'),
	"session ...cafe is valid\nWARNING: this session's 2015 day 1 input differs from the stored one; it belongs to a different account than the stored inputs\nstored in aoc.sqlite and ~/.aoc\n",
	'valid key for another account stored with a warning');
is($storedSession->(), 'cafe', 'new key in the database, session= prefix stripped');
is($aocFile->(), "session=cafe\n", 'new key in ~/.aoc');
is(sprintf('%o', (stat "$tmp/.aoc")[2] & 07777), '600', '~/.aoc only readable by its owner');

kill 'TERM', $pid;
waitpid($pid, 0);

done_testing();
