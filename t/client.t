use strict;
use warnings;

use Test::More;

use File::Temp qw(tempdir);
use IO::Socket::INET;

use AOC::Client qw(:all);

# response parsing; messages follow the wording adventofcode.com uses
my $page = sub { "<html><body><main><article><p>$_[0]</p></article></main></body></html>" };

my @cases = (
	["That's the right answer! You are <span class=\"day-success\">one gold star</span> closer to saving Christmas.",
		'correct', undef],
	["That's not the right answer. If you're stuck, make sure you're using the full input data. Please wait one minute before trying again. (You guessed <span style=\"white-space:nowrap;\"><code>42</code>.)</span>",
		'wrong', 60],
	["That's not the right answer; your answer is too high. Please wait one minute before trying again.",
		'too_high', 60],
	["That's not the right answer; your answer is too low. Because you have guessed incorrectly 6 times on this puzzle, please wait 5 minutes before trying again.",
		'too_low', 300],
	["You gave an answer too recently; you have to wait after submitting an answer before trying again. You have 34s left to wait.",
		'wait', 34],
	["You gave an answer too recently; you have to wait after submitting an answer before trying again. You have 4m 12s left to wait.",
		'wait', 252],
	["You don't seem to be solving the right level. Did you already complete it? <a href=\"/2023/day/1\">[Return to Day 1]</a>",
		'wrong_level', undef],
	["Something new &amp; unexpected.",
		undef, undef],
);

for my $case (@cases) {
	my ($html, $verdict, $wait) = @$case;
	my $r = parseResponse($page->($html));
	is($r->{'verdict'}, $verdict, 'verdict ' . ($verdict // 'undef'));
	is($r->{'wait_seconds'}, $wait, 'wait for ' . ($verdict // 'undef'));
	unlike($r->{'message'}, qr/[<>]/, 'tags stripped');
}

is(parseResponse($page->("That's not the right answer &amp; stuff"))->{'message'}, "That's not the right answer & stuff", 'entities decoded');
is(AOC::Client::urlEncode('a b&c=d/ü'), 'a%20b%26c%3Dd%2F%C3%BC', 'url encoding');

# fake server: records each request and answers by path
my $tmp = tempdir(CLEANUP => 1);
my $server = IO::Socket::INET->new('LocalAddr' => '127.0.0.1', 'LocalPort' => 0, 'Listen' => 5, 'ReuseAddr' => 1) or die $!;
my $port = $server->sockport();

my $pid = fork() // die $!;
if (!$pid) {
	my $n = 0;
	while (my $client = $server->accept()) {
		my $req = '';
		while (my $line = <$client>) {
			$req .= $line;
			last if $line eq "\r\n";
		}
		my ($len) = ($req =~ /^Content-Length:\s*(\d+)/mi);
		if ($len) {
			read($client, my $body, $len);
			$req .= $body;
		}

		open(my $fh, '>', "$tmp/req" . $n++) or die;
		print $fh $req;
		close $fh;

		my ($status, $content) =
			$req =~ m{^GET /2023/day/1/input}  ? (200, "1\n2\n") :
			$req =~ m{^GET /2023/day/25/input} ? (404, "Please don't repeatedly request this endpoint before it unlocks!\n") :
			$req =~ m{^POST /2023/day/1/answer} ? (200, $page->("That's the right answer!")) :
			(500, "unexpected\n");

		print $client "HTTP/1.1 $status X\r\nContent-Type: text/plain\r\nContent-Length: " . length($content) . "\r\nConnection: close\r\n\r\n$content";
		close $client;
	}
	exit 0;
}

$ENV{'AOC_BASE'} = "http://127.0.0.1:$port";

my $lastRequest = do {
	my $n = 0;
	sub { local $/; open(my $fh, '<', "$tmp/req" . $n++) or die; return scalar <$fh> };
};

for my $transport ('HTTP::Tiny', 'curl') {
	local $AOC::Client::useCurl = $transport eq 'curl';

	is(fetchInput(2023, 1, 'tok'), "1\n2\n", "$transport: input fetched");
	my $req = $lastRequest->();
	like($req, qr/^Cookie: session=tok\r$/m, "$transport: cookie sent");
	like($req, qr{^User-Agent: github\.com/arroo/advent}m, "$transport: user agent sent");

	eval { fetchInput(2023, 25, 'tok') };
	like($@, qr/HTTP 404: Please don't repeatedly request/, "$transport: error status reported");
	$lastRequest->();

	my $r = submitAnswer(2023, 1, 2, 'a b', 'tok');
	is($r->{'verdict'}, 'correct', "$transport: submission parsed");
	$req = $lastRequest->();
	like($req, qr/^Content-Type: application\/x-www-form-urlencoded\r$/m, "$transport: form content type");
	like($req, qr/\r\n\r\nanswer=a%20b&level=2\z/, "$transport: form body");
}

eval { submitAnswer(2023, 1, 3, '1', 'tok') };
like($@, qr/part must be 1 or 2/, 'bad part rejected');
eval { fetchInput(2023, 1, undef) };
like($@, qr/no session cookie/, 'missing session rejected');

kill 'TERM', $pid;
waitpid($pid, 0);

done_testing();
