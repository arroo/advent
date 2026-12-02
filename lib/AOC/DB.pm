package AOC::DB;

use strict;
use warnings;

require Exporter;

use Cwd qw(abs_path);
use DBI;
use File::Basename qw(dirname);

use AOC::Client qw(fetchInput);

our @ISA = qw(Exporter);
our %EXPORT_TAGS = (
	'all' => [qw(
		dbPath
		connectDB
		session
		setSession
		storedInput
		storeInput
		input
		sameInput
		recordAttempt
		correctAnswer
		submitBlocker
		recordVerdict
	)],
);
our @EXPORT_OK = (@{$EXPORT_TAGS{'all'}});

my $schemaVersion = 1;

# aoc.sqlite at the repo root, unless AOC_DB says otherwise
# abs_path resolves the ~/lib/AOC symlink back into the repo
sub dbPath {
	return $ENV{'AOC_DB'} // dirname(abs_path(__FILE__)) . '/../../aoc.sqlite';
}

sub connectDB {
	my ($path) = @_;

	$path //= dbPath();

	my $dbh = DBI->connect("dbi:SQLite:dbname=$path", '', '', {
		'RaiseError' => 1,
		'PrintError' => 0,
		'AutoCommit' => 1,
		'sqlite_unicode' => 1,
	});

	# wait instead of failing if a sqlite3 CLI session has the file locked
	$dbh->sqlite_busy_timeout(5000);

	migrate($dbh);

	return $dbh;
}

sub migrate {
	my ($dbh) = @_;

	my ($version) = $dbh->selectrow_array('PRAGMA user_version');

	return if $version >= $schemaVersion;

	$dbh->begin_work();

	if ($version < 1) {
		$dbh->do($_) for (
			q|CREATE TABLE IF NOT EXISTS cookies (
				key   TEXT PRIMARY KEY NOT NULL,
				value TEXT NOT NULL
			)|,
			q|CREATE TABLE IF NOT EXISTS inputs (
				year       INTEGER NOT NULL,
				day        INTEGER NOT NULL,
				body       TEXT    NOT NULL,
				fetched_at TEXT    NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%SZ', 'now')),
				PRIMARY KEY (year, day)
			) STRICT|,
			q|CREATE TABLE IF NOT EXISTS attempts (
				id           INTEGER PRIMARY KEY,
				year         INTEGER NOT NULL,
				day          INTEGER NOT NULL,
				part         INTEGER NOT NULL CHECK (part IN (1, 2)),
				answer       TEXT    NOT NULL,
				first_seen   TEXT    NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%SZ', 'now')),
				last_seen    TEXT    NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%SZ', 'now')),
				runs         INTEGER NOT NULL DEFAULT 1,
				submitted_at TEXT,
				verdict      TEXT CHECK (verdict IN
				               ('correct','wrong','too_high','too_low','wait','wrong_level','already_done')),
				wait_until   TEXT,
				response     TEXT,
				UNIQUE (year, day, part, answer)
			) STRICT|,
			q|CREATE VIEW IF NOT EXISTS status AS
			SELECT year, day, part,
				MAX(verdict = 'correct')                           AS solved,
				MAX(CASE WHEN verdict = 'correct' THEN answer END) AS answer,
				COUNT(*)                                           AS distinct_answers,
				SUM(submitted_at IS NOT NULL)                      AS submissions
			FROM attempts GROUP BY year, day, part|,
			q|CREATE VIEW IF NOT EXISTS bounds AS
			SELECT year, day, part,
				MAX(CASE WHEN verdict = 'too_low'  THEN CAST(answer AS INTEGER) END) AS above,
				MIN(CASE WHEN verdict = 'too_high' THEN CAST(answer AS INTEGER) END) AS below
			FROM attempts GROUP BY year, day, part|,
		);

		# the stored session predates the current one in ~/.aoc
		if (defined(my $session = sessionFromFile())) {
			setSession($dbh, $session);
		}
	}

	$dbh->do("PRAGMA user_version = $schemaVersion");

	$dbh->commit();

	return;
}

# ~/.aoc holds "session=<token>"; return just the token
sub sessionFromFile {
	my $file = "$ENV{'HOME'}/.aoc";

	open(my $fh, '<', $file) or return;
	my $line = <$fh>;
	close $fh;

	return if !defined $line;

	$line =~ s/^\s*(?:session=)?|\s+$//g;

	return length $line ? $line : undef;
}

sub session {
	my ($dbh) = @_;

	my ($value) = $dbh->selectrow_array(q|SELECT value FROM cookies WHERE key = 'session'|);

	return $value;
}

sub setSession {
	my ($dbh, $value) = @_;

	$dbh->do(
		q|INSERT INTO cookies (key, value) VALUES ('session', ?)
		ON CONFLICT (key) DO UPDATE SET value = excluded.value|,
		undef,
		$value,
	);

	return;
}

sub storedInput {
	my ($dbh, $year, $day) = @_;

	my ($body) = $dbh->selectrow_array(
		q|SELECT body FROM inputs WHERE year = ? AND day = ?|,
		undef,
		$year, $day,
	);

	return $body;
}

sub storeInput {
	my ($dbh, $year, $day, $body) = @_;

	$dbh->do(
		q|INSERT INTO inputs (year, day, body) VALUES (?, ?, ?)
		ON CONFLICT (year, day) DO UPDATE SET body = excluded.body, fetched_at = excluded.fetched_at|,
		undef,
		$year, $day, $body,
	);

	return;
}

# the day's real input: stored copy, else the day directory's input file, else downloaded
sub input {
	my ($dbh, $year, $day, $dir) = @_;

	my $body = storedInput($dbh, $year, $day);
	return $body if defined $body;

	my $file = defined $dir ? "$dir/input" : undef;
	if (defined $file && open(my $fh, '<', $file)) {
		local $/;
		$body = <$fh>;
		close $fh;
	} else {
		$body = fetchInput($year, $day, session($dbh));
	}

	storeInput($dbh, $year, $day, $body);

	return $body;
}

# compare chomped lines (as read by slurp) with a stored input body
sub sameInput {
	my ($lines, $body) = @_;

	(my $normalized = $body) =~ s/\r\n/\n/g;
	$normalized =~ s/\n+\z//;

	my $read = join("\n", @$lines);
	$read =~ s/\n+\z//;

	return $read eq $normalized;
}

# store an answer, or bump its run count if it was seen before
# a correct answer's run count stops at the run that was confirmed correct
# returns the row as a hash ref, with is_new set for first sightings
sub recordAttempt {
	my ($dbh, $year, $day, $part, $answer) = @_;

	$answer =~ s/^\s+|\s+$//g;

	my ($existing) = $dbh->selectrow_array(
		q|SELECT id FROM attempts WHERE year = ? AND day = ? AND part = ? AND answer = ?|,
		undef,
		$year, $day, $part, $answer,
	);

	my $row = $dbh->selectrow_hashref(
		q|INSERT INTO attempts (year, day, part, answer) VALUES (?, ?, ?, ?)
		ON CONFLICT (year, day, part, answer)
		DO UPDATE SET
			runs = CASE WHEN verdict = 'correct' THEN runs ELSE runs + 1 END,
			last_seen = excluded.last_seen
		RETURNING *|,
		undef,
		$year, $day, $part, $answer,
	);

	$row->{'is_new'} = !defined $existing;

	return $row;
}

sub correctAnswer {
	my ($dbh, $year, $day, $part) = @_;

	my ($answer) = $dbh->selectrow_array(
		q|SELECT answer FROM attempts WHERE year = ? AND day = ? AND part = ? AND verdict = 'correct'|,
		undef,
		$year, $day, $part,
	);

	return $answer;
}

# why an attempt must not be submitted, or undef when it can be
sub submitBlocker {
	my ($dbh, $attempt) = @_;

	my ($year, $day, $part, $answer) = @{$attempt}{qw(year day part answer)};

	my $correct = correctAnswer($dbh, $year, $day, $part);
	return "already solved ($correct)" if defined $correct;

	return "already submitted ($attempt->{'verdict'})" if defined $attempt->{'submitted_at'};

	# the server's cooldown applies to every submission
	my ($waitUntil) = $dbh->selectrow_array(
		q|SELECT MAX(wait_until) FROM attempts WHERE wait_until > strftime('%Y-%m-%dT%H:%M:%SZ', 'now')|,
	);
	return "cooling down until $waitUntil" if defined $waitUntil;

	if ($answer =~ /^-?\d+$/) {
		my ($above, $below) = $dbh->selectrow_array(
			q|SELECT above, below FROM bounds WHERE year = ? AND day = ? AND part = ?|,
			undef,
			$year, $day, $part,
		);
		return "too low (must be above $above)" if defined $above && $answer <= $above;
		return "too high (must be below $below)" if defined $below && $answer >= $below;
	}

	return undef;
}

# store a submission result from AOC::Client::submitAnswer
# a wait verdict leaves the attempt unsubmitted, since the server never judged it
sub recordVerdict {
	my ($dbh, $id, $result) = @_;

	my $wait = $result->{'wait_seconds'};

	$dbh->do(
		q{UPDATE attempts SET
			submitted_at = CASE WHEN ?1 = 'wait' THEN NULL ELSE strftime('%Y-%m-%dT%H:%M:%SZ', 'now') END,
			verdict = ?1,
			wait_until = CASE WHEN ?2 IS NULL THEN NULL ELSE strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '+' || ?2 || ' seconds') END,
			response = ?3
		WHERE id = ?4},
		undef,
		$result->{'verdict'}, $wait, $result->{'message'}, $id,
	);

	return;
}

1;
