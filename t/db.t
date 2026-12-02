use strict;
use warnings;

use Test::More;

use Cwd qw(abs_path getcwd);
use File::Temp qw(tempdir);

my $tmp = tempdir(CLEANUP => 1);

# keep the real ~/.aoc and aoc.sqlite out of it
$ENV{'HOME'} = $tmp;
$ENV{'AOC_DB'} = "$tmp/aoc.sqlite";
# nothing here should download; if something tries, it hits a closed local port
$ENV{'AOC_BASE'} = 'http://127.0.0.1:9';
delete @ENV{qw(AOC_YEAR AOC_DAY)};

open(my $fh, '>', "$tmp/.aoc") or die $!;
print $fh "session=abc123\n";
close $fh;

use AOC::DB qw(:all);

my $dbh = connectDB();

is(($dbh->selectrow_array('PRAGMA user_version'))[0], 1, 'schema version set');
is(session($dbh), 'abc123', 'session imported from ~/.aoc without the session= prefix');

setSession($dbh, 'def456');
is(session($dbh), 'def456', 'session updated');

# reconnecting must not re-import ~/.aoc over the stored session
$dbh = connectDB();
is(session($dbh), 'def456', 'migration runs once');

# attempts
my $a = recordAttempt($dbh, 2023, 18, 1, " 42\n");
is($a->{'answer'}, '42', 'answer trimmed');
ok($a->{'is_new'}, 'first sighting is new');

$a = recordAttempt($dbh, 2023, 18, 1, '42');
ok(!$a->{'is_new'}, 'repeat is not new');
is($a->{'runs'}, 2, 'repeat bumps runs');

recordAttempt($dbh, 2023, 18, 2, '42');
recordAttempt($dbh, 2023, 18, 1, '43');

# once an answer is confirmed correct its run count stops; wrong answers keep counting
$dbh->do(q|UPDATE attempts SET verdict = 'correct' WHERE part = 2 AND answer = '42'|);
$a = recordAttempt($dbh, 2023, 18, 2, '42');
is($a->{'runs'}, 1, 'correct answer: runs not incremented');
ok(!$a->{'is_new'}, 'correct answer seen again is not new');
is(recordAttempt($dbh, 2023, 18, 2, '42')->{'runs'}, 1, 'correct answer: runs still not incremented');
is(recordAttempt($dbh, 2023, 18, 1, '42')->{'runs'}, 3, 'unconfirmed answer keeps counting');
$dbh->do(q|UPDATE attempts SET verdict = NULL WHERE part = 2|);
is(($dbh->selectrow_array('SELECT COUNT(*) FROM attempts'))[0], 3, 'one row per distinct year/day/part/answer');

ok(!defined correctAnswer($dbh, 2023, 18, 1), 'no correct answer yet');
$dbh->do(q|UPDATE attempts SET verdict = 'correct' WHERE part = 1 AND answer = '43'|);
is(correctAnswer($dbh, 2023, 18, 1), '43', 'correct answer found');
is_deeply(
	$dbh->selectrow_hashref('SELECT * FROM status WHERE part = 1'),
	{year => 2023, day => 18, part => 1, solved => 1, answer => '43', distinct_answers => 2, submissions => 0},
	'status view',
);

eval { $dbh->do(q|UPDATE attempts SET verdict = 'maybe'|) };
ok($@, 'unknown verdict rejected');

# inputs
ok(sameInput(['a', 'b'], "a\nb\n"), 'trailing newline ignored');
ok(sameInput(['a', 'b'], "a\r\nb\r\n"), 'CRLF ignored');
ok(!sameInput(['a'], "a\nb\n"), 'different input detected');

mkdir "$tmp/day";
open($fh, '>', "$tmp/day/input") or die $!;
print $fh "1\n2\n3\n";
close $fh;
is(input($dbh, 2023, 1, "$tmp/day"), "1\n2\n3\n", 'input imported from the day directory');
unlink "$tmp/day/input";
is(input($dbh, 2023, 1, "$tmp/day"), "1\n2\n3\n", 'input served from the database afterwards');

# end to end: a solution run from a YYYY/DD directory
my $lib = abs_path('lib');
my $dir = "$tmp/2023/05";
system('mkdir', '-p', $dir) == 0 or die;

open($fh, '>', "$dir/solve.pl") or die $!;
print $fh <<'PERL';
use strict;
use warnings;
use AOC::Base qw(main);
main(sub { scalar @{$_[0]} }, sub { my $l = shift; @$l = (); 'cleared' });
PERL
close $fh;

open($fh, '>', "$dir/input") or die $!;
print $fh "x\ny\nz\n";
close $fh;

open($fh, '>', "$dir/sample") or die $!;
print $fh "x\n";
close $fh;

my $run = sub {
	my ($part, $file) = @_;
	return scalar `cd $dir && perl -I$lib solve.pl $part < $file 2>&1`;
};

is($run->(1, 'input'), "3\n[aoc] 2023 day 5 part 1: new answer recorded\n", 'real input recorded');
is($run->(1, 'input'), "3\n[aoc] 2023 day 5 part 1: seen before (run 2)\n", 'repeat run reported');
is($run->(1, 'sample'), "1\n", 'sample run prints only the answer');
is($run->(2, 'input'), "cleared\n[aoc] 2023 day 5 part 2: new answer recorded\n", 'input check uses lines from before the solver ran');

$dbh = connectDB();
is(($dbh->selectrow_array('SELECT COUNT(*) FROM attempts WHERE year = 2023 AND day = 5'))[0], 2, 'sample answer not stored');

done_testing();
