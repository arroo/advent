package AOC::Client;

# talks to adventofcode.com using core perl only:
# HTTP::Tiny when SSL support is available, otherwise the curl program

use strict;
use warnings;

require Exporter;

use HTTP::Tiny;
use IPC::Open3 qw(open3);

our @ISA = qw(Exporter);
our %EXPORT_TAGS = (
	'all' => [qw(
		fetchInput
		fetchProblem
		checkSession
		submitAnswer
		parseResponse
	)],
);
our @EXPORT_OK = (@{$EXPORT_TAGS{'all'}});

# set to force the curl fallback (used by tests)
our $useCurl;

sub baseURL {
	return $ENV{'AOC_BASE'} // 'https://adventofcode.com';
}

sub userAgent {
	return $ENV{'AOC_USER_AGENT'} // 'github.com/arroo/advent';
}

sub urlEncode {
	my ($value) = @_;

	utf8::encode($value) if utf8::is_utf8($value);
	$value =~ s/([^A-Za-z0-9\-._~])/sprintf('%%%02X', ord $1)/ge;

	return $value;
}

# returns (status code, body); status 599 means the request never completed
sub request {
	my ($method, $url, $session, $form) = @_;

	# tests (run through prove, which sets HARNESS_ACTIVE) must never reach the real server
	if (defined $ENV{'HARNESS_ACTIVE'} && $url =~ m{^https?://(?:[^/]*\.)?adventofcode\.com(?:[:/]|\z)}i) {
		die "refusing to contact $url while tests are running; point AOC_BASE at a local server\n";
	}

	my %headers = ('Cookie' => "session=$session");
	my $body;
	if (defined $form) {
		$headers{'Content-Type'} = 'application/x-www-form-urlencoded';
		$body = join('&', map { "$_=" . urlEncode($form->{$_}) } sort keys %$form);
	}

	if ($useCurl || !HTTP::Tiny->can_ssl()) {
		return curlRequest($method, $url, \%headers, $body);
	}

	my $res = HTTP::Tiny->new('agent' => userAgent(), 'timeout' => 15)->request(
		$method,
		$url,
		{'headers' => \%headers, (defined $body ? ('content' => $body) : ())},
	);

	return ($res->{'status'}, $res->{'content'});
}

# options go to curl on stdin (-K -) so the session cookie never shows up in ps
sub curlRequest {
	my ($method, $url, $headers, $body) = @_;

	my $quote = sub { (my $v = $_[0]) =~ s/(["\\])/\\$1/g; return qq|"$v"| };

	my @config = (
		'silent',
		'show-error',
		'max-time = 15',
		'user-agent = ' . $quote->(userAgent()),
		'request = ' . $method,
		(map { 'header = ' . $quote->("$_: $headers->{$_}") } sort keys %$headers),
		(defined $body ? ('data-raw = ' . $quote->($body)) : ()),
		'write-out = "\n%{http_code}"',
		'url = ' . $quote->($url),
	);

	my $pid = open3(my $in, my $out, undef, 'curl', '-K', '-');
	print $in map { "$_\n" } @config;
	close $in;

	my $output = do { local $/; <$out> } // '';
	waitpid($pid, 0);

	return (599, "curl failed with exit code " . ($? >> 8)) if $? != 0;

	$output =~ s/\n(\d{3})\z// or return (599, "unexpected curl output");

	return ($1, $output);
}

# first line of an error page, for die messages
sub summarize {
	my ($status, $content) = @_;

	my ($line) = split /\n/, ($content // '');

	return "HTTP $status" . (defined $line && length $line ? ": $line" : '');
}

# download a day's input; dies when it isn't available
sub fetchInput {
	my ($year, $day, $session) = @_;

	die "no session cookie\n" if !defined $session;

	my ($status, $content) = request('GET', baseURL() . "/$year/day/$day/input", $session);

	die "fetching $year day $day input failed: " . summarize($status, $content) . "\n" if $status != 200;

	return $content;
}

# download a day's puzzle page; with a session it includes part 2 once that is unlocked
# dies when it isn't available
sub fetchProblem {
	my ($year, $day, $session) = @_;

	die "no session cookie\n" if !defined $session;

	my ($status, $content) = request('GET', baseURL() . "/$year/day/$day", $session);

	die "fetching $year day $day puzzle failed: " . summarize($status, $content) . "\n" if $status != 200;

	return $content;
}

# check a session by downloading 2015 day 1's input, which needs a logged-in session
# returns {valid => 1|0|undef, status, message, input}; valid is undef when the server
# couldn't be reached or failed, so nothing is known about the session
sub checkSession {
	my ($session) = @_;

	my ($status, $content) = request('GET', baseURL() . '/2015/day/1/input', $session);

	my %result = ('status' => $status, 'message' => summarize($status, $content), 'input' => undef);

	if ($status == 200) {
		$result{'valid'} = 1;
		$result{'input'} = $content;
	} elsif ($status >= 400 && $status < 500) {
		$result{'valid'} = 0;
	} else {
		$result{'valid'} = undef;
	}

	return \%result;
}

# submit an answer and return the parsed result (see parseResponse)
# dies when the server doesn't return a result page
sub submitAnswer {
	my ($year, $day, $part, $answer, $session) = @_;

	die "no session cookie\n" if !defined $session;
	die "part must be 1 or 2\n" if $part !~ /^[12]$/;

	my ($status, $content) = request(
		'POST',
		baseURL() . "/$year/day/$day/answer",
		$session,
		{'level' => $part, 'answer' => $answer},
	);

	die "submitting $year day $day part $part failed: " . summarize($status, $content) . "\n" if $status != 200;

	return parseResponse($content);
}

# turn the answer page into {verdict, wait_seconds, message}
# verdict: correct, wrong, too_high, too_low, wait, wrong_level, or undef if unrecognized
# wait_seconds: how long the server says to wait before the next submission, if it says
sub parseResponse {
	my ($html) = @_;

	my ($article) = ($html =~ m{<article\b[^>]*>(.*?)</article>}is);
	$article //= $html;

	(my $message = $article) =~ s/<[^>]*>//g;
	my %entities = ('amp' => '&', 'lt' => '<', 'gt' => '>', 'quot' => '"', 'apos' => "'", 'nbsp' => ' ');
	$message =~ s{&(?:#(\d+)|#x([0-9a-f]+)|(\w+));}{
		defined $1 ? chr($1) : defined $2 ? chr(hex $2) : ($entities{$3} // "&$3;")
	}gie;
	$message =~ s/\s+/ /g;
	$message =~ s/^ | $//g;

	my %result = ('verdict' => undef, 'wait_seconds' => undef, 'message' => $message);

	if ($message =~ /That's the right answer/i) {
		$result{'verdict'} = 'correct';

	} elsif ($message =~ /That's not the right answer/i) {
		$result{'verdict'} = 'wrong';
		if ($message =~ /your answer is too (high|low)/i) {
			$result{'verdict'} = 'too_' . lc $1;
		}

		if ($message =~ /wait (one|\d+) minutes? before trying again/i) {
			$result{'wait_seconds'} = 60 * ($1 eq 'one' ? 1 : $1);
		}

	} elsif ($message =~ /You gave an answer too recently/i) {
		$result{'verdict'} = 'wait';
		if ($message =~ /You have (?:(\d+)m)?\s*(?:(\d+)s)? left to wait/i) {
			$result{'wait_seconds'} = 60 * ($1 // 0) + ($2 // 0);
		}

	} elsif ($message =~ /You don't seem to be solving the right level/i) {
		# part 2 not unlocked yet, or the part is already solved
		$result{'verdict'} = 'wrong_level';
	}

	return \%result;
}

1;
