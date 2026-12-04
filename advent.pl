#!/usr/bin/env perl

use strict;
use warnings;

use FindBin;
use lib "$FindBin::Bin/lib";

use Getopt::Long qw(GetOptionsFromArray);

use AOC::Client qw(checkSession fetchInput fetchProblem submitAnswer);
use AOC::DB qw(connectDB correctAnswer input recordAttempt session setSession storedInput storeInput submitBlocker recordVerdict);

my $root = $FindBin::Bin;

# day modules exist from this year on; earlier years use per-day solve.pl scripts
my $firstModuleYear = 2026;

# the first Advent of Code
my $firstYear = 2015;

# seconds between input downloads, to go easy on the server
my $fetchDelay = 10;

my %commands = (
	'setup' => \&setup,
	'run' => \&run,
	'fetch' => \&fetch,
	'problem' => \&problem,
	'input' => \&inputCommand,
	'submit' => \&submit,
	'session' => \&sessionCommand,
);

sub usage {
	return <<"USAGE";
usage: $0 <command> [args]

commands:
  setup [YEAR] [DAYS]   create YEAR/01/Solve.pm .. YEAR/DAYS/Solve.pm, skipping files
                        and folders that exist
                        no args:      current year, 12 days
                        one arg > 31: that year, 12 days
                        one arg <= 31: current year, that many days
  run [YEAR [DAY [PART]]] [--no-submit]
  run all [--no-submit]
                        solve with the real input, record answers in aoc.sqlite and
                        submit them unless the part is already solved
                        no args: today's puzzle; YEAR: every day of that year;
                        all: every year from $firstModuleYear on
                        with input piped in (run YEAR DAY < sample) that input is
                        used instead, and nothing is recorded or submitted
  fetch [YEAR [DAY]] [--force]
  fetch all [--force]
                        download inputs into aoc.sqlite, skipping stored ones unless
                        --force; no args: today's input; YEAR: every day of that
                        year; all: every year from $firstYear on
                        a single day's downloaded input is printed to stdout as is
                        (status lines go to stderr)
  problem [YEAR DAY]    download the puzzle page (with part 2 once it's unlocked) to
                        YEAR/DD/problem.html, replacing any earlier copy;
                        no YEAR DAY: today's puzzle
  input [YEAR DAY]      print the day's input as is, downloading it if it isn't
                        stored; no YEAR DAY: today's puzzle
  submit [YEAR DAY] PART
                        read an answer from stdin (piped, or typed at the prompt),
                        record it in aoc.sqlite and submit it, with the same skip
                        rules as run; no YEAR DAY: today's puzzle
  session [--set=KEY]   check that the stored session cookie still works (by
                        downloading 2015 day 1's input); --set checks KEY and, if it
                        works, stores it in aoc.sqlite and ~/.aoc
USAGE
}

sub currentYear {
	return (localtime)[5] + 1900;
}

# puzzles unlock at midnight US Eastern (UTC-5)
sub easternToday {
	my @t = gmtime(time - 5 * 3600);

	return ($t[5] + 1900, $t[4] + 1, $t[3]);
}

sub isUnlocked {
	my ($year, $day) = @_;

	my ($y, $m, $d) = easternToday();

	return $year < $y || ($year == $y && $m == 12 && $day <= $d);
}

# work out (year, days) from setup's 0-2 optional numbers
sub setupArgs {
	my @args = @_;

	die "setup takes at most 2 numbers\n" if scalar @args > 2;

	for my $arg (@args) {
		die "not a number: $arg\n" if $arg !~ /^\d+$/;
	}

	my ($year, $days);
	if (scalar @args == 0) {
		($year, $days) = (currentYear(), 12);
	} elsif (scalar @args == 1 && $args[0] > 31) {
		($year, $days) = ($args[0], 12);
	} elsif (scalar @args == 1) {
		($year, $days) = (currentYear(), $args[0]);
	} else {
		($year, $days) = @args;
	}

	$year += 0;
	$days += 0;

	die "year must have 4 digits: $year\n" if $year !~ /^\d{4}$/;
	die "day count must be at least 1\n" if $days < 1;

	return ($year, $days);
}

sub dayModule {
	my ($year, $day) = @_;

	my $pkg = dayPackage($year, $day);

	return <<"MODULE";
package $pkg;

use strict;
use warnings;

require Exporter;

use Data::Dumper;
\$Data::Dumper::Sortkeys = 1;

our \@ISA = qw(Exporter);
our \@EXPORT_OK = qw(partOne partTwo);

sub partOne {
	my (\$lines) = \@_;

	return undef;
}

sub partTwo {
	my (\$lines) = \@_;

	return undef;
}

1;
MODULE
}

# the package a day's module declares
sub dayPackage {
	my ($year, $day) = @_;

	return sprintf('AOC::%d::%02d::Solve', $year, $day);
}

# a day's module, relative to the repo root
sub dayModulePath {
	my ($year, $day) = @_;

	return sprintf('%d/%02d/Solve.pm', $year, $day);
}

# create a folder (relative to the repo root) if it doesn't exist; returns 1 if it was created
sub ensureDir {
	my ($name) = @_;

	return 0 if -d "$root/$name";

	mkdir "$root/$name" or die "can't create $root/$name: $!\n";
	print "created $name/\n";

	return 1;
}

sub setup {
	my ($year, $days) = setupArgs(@_);

	my $created = ensureDir($year);

	for my $day (1 .. $days) {
		$created += ensureDir(sprintf('%d/%02d', $year, $day));

		my $name = dayModulePath($year, $day);
		my $file = "$root/$name";

		next if -e $file;

		open(my $fh, '>', $file) or die "can't create $file: $!\n";
		print $fh dayModule($year, $day);
		close $fh or die "can't write $file: $!\n";

		print "created $name\n";
		$created++;
	}

	print "$year: $days days, nothing to create\n" if $created == 0;

	return;
}

# day numbers that have a module in a year's folder
sub moduleDays {
	my ($year) = @_;

	return sort { $a <=> $b } map { m{/(\d\d)/Solve\.pm$} ? $1 + 0 : () } glob("$root/$year/[0-9][0-9]/Solve.pm");
}

# work out [year, day, [parts]] targets from run's 0-3 optional arguments
sub runTargets {
	my @args = @_;

	die "run takes at most 3 arguments\n" if scalar @args > 3;

	if (scalar @args == 0) {
		my ($year, $month, $day) = easternToday();
		die "no puzzle today: puzzles are released in December\n" if $month != 12;

		return [$year, $day, [1, 2]];
	}

	if ($args[0] eq 'all') {
		die "run all takes no other arguments\n" if scalar @args > 1;

		my @targets;
		for my $year ($firstModuleYear .. currentYear()) {
			push @targets, map { [$year, $_, [1, 2]] } moduleDays($year);
		}
		die "no day modules found\n" if scalar @targets == 0;

		return @targets;
	}

	for my $arg (@args) {
		die "not a number: $arg\n" if $arg !~ /^\d+$/;
	}

	my ($year, $day, $part) = map { $_ + 0 } @args;

	die "year must have 4 digits: $year\n" if $year !~ /^\d{4}$/;
	die "part must be 1 or 2\n" if defined $part && $part != 1 && $part != 2;

	if (!defined $day) {
		my @days = moduleDays($year);
		die "no day modules in $year/; create them with: $0 setup $year\n" if scalar @days == 0;

		return map { [$year, $_, [1, 2]] } @days;
	}

	return [$year, $day, defined $part ? [$part] : [1, 2]];
}

# load YEAR/DD/Solve.pm and return its package name
sub loadDay {
	my ($year, $day) = @_;

	my $name = dayModulePath($year, $day);
	my $file = "$root/$name";

	die "$name doesn't exist; create it with: $0 setup $year\n" if !-e $file;

	require $file;

	return dayPackage($year, $day);
}

# the day's input as chomped lines, the same shape slurp produces
sub inputLines {
	my ($dbh, $year, $day) = @_;

	(my $body = input($dbh, $year, $day)) =~ s/\r?\n\z//;

	return [split /\r?\n/, $body, -1];
}

# stdin's chomped lines when it is a pipe or a redirected file, otherwise undef
# (a terminal or /dev/null is not input, so interactive and cron runs work as usual)
sub pipedLines {
	return undef if !-p STDIN && !-f STDIN;

	my @lines = <STDIN>;
	die "no input on stdin\n" if scalar @lines == 0;

	chomp @lines;

	return \@lines;
}

# ANSI colour on a terminal, unless AOC_NO_COLOUR (or the NO_COLOR convention) is set to anything
sub useColour {
	return 0 if defined $ENV{'AOC_NO_COLOUR'} || defined $ENV{'NO_COLOR'};

	return -t STDOUT ? 1 : 0;
}

my %colourCodes = (
	'green' => 32,
	'red' => 31,
);

sub colour {
	my ($name, $text) = @_;

	return $text if !useColour();

	return "\e[$colourCodes{$name}m$text\e[0m";
}

# verdicts that mean the server rejected the answer
my %wrongVerdicts = map { $_ => 1 } qw(wrong too_high too_low);

# green when the answer is the known correct one, red when it is known to be wrong
# (another answer is correct, or the server rejected this one), otherwise undef
sub answerColour {
	my ($dbh, $attempt) = @_;

	my $correct = correctAnswer($dbh, @{$attempt}{qw(year day part)});
	if (defined $correct) {
		return $correct eq $attempt->{'answer'} ? 'green' : 'red';
	}

	return 'red' if defined $attempt->{'verdict'} && exists $wrongVerdicts{$attempt->{'verdict'}};

	return undef;
}

# record an answer, submit it unless that's blocked or $noSubmit is set, and return a status line
sub recordAndSubmit {
	my ($dbh, $year, $day, $part, $answer, $noSubmit) = @_;

	my $attempt = recordAttempt($dbh, $year, $day, $part, $answer);
	# a correct answer's run count no longer changes, so it isn't shown
	my @status = (
		$attempt->{'is_new'} ? 'new answer' :
		($attempt->{'verdict'} // '') eq 'correct' ? 'seen before' :
		"seen before (run $attempt->{'runs'})"
	);

	my $blocker = $noSubmit ? 'not submitted (--no-submit)' : submitBlocker($dbh, $attempt);
	if (defined $blocker) {
		push @status, $blocker;
	} else {
		my $result = submitAnswer($year, $day, $part, $attempt->{'answer'}, session($dbh));
		recordVerdict($dbh, $attempt->{'id'}, $result);

		my $verdict = $result->{'verdict'} // "unrecognised response: $result->{'message'}";
		push @status, "submitted: $verdict";
		push @status, "wait $result->{'wait_seconds'}s" if defined $result->{'wait_seconds'};

		$attempt->{'verdict'} = $result->{'verdict'};
	}

	my $shown = $attempt->{'answer'};
	my $colour = answerColour($dbh, $attempt);
	$shown = colour($colour, $shown) if defined $colour;

	return sprintf("%d/%02d part %d: %s (%s)\n", $year, $day, $part, $shown, join(', ', @status));
}

sub run {
	my @args = @_;

	my $noSubmit;
	GetOptionsFromArray(\@args, 'no-submit' => \$noSubmit) or die "usage: $0 run [YEAR [DAY [PART]]] [--no-submit]\n";

	my @targets = runTargets(@args);

	# input piped or redirected in (e.g. a sample) is only solved: never recorded or submitted
	my $stdinLines = pipedLines();
	die "piped input needs a single day: $0 run YEAR DAY [PART] < FILE\n" if defined $stdinLines && scalar @targets != 1;

	my $dbh = defined $stdinLines ? undef : connectDB();

	for my $target (@targets) {
		my ($year, $day, $parts) = @$target;

		my $label = sprintf('%d/%02d', $year, $day);

		if (!defined $stdinLines && !isUnlocked($year, $day)) {
			print "$label: not unlocked yet\n";
			next;
		}

		my $pkg = loadDay($year, $day);
		my $lines = $stdinLines // inputLines($dbh, $year, $day);
		my $parse = $pkg->can('parse');

		for my $part (@$parts) {
			my $name = $part == 1 ? 'partOne' : 'partTwo';
			my $solver = $pkg->can($name);
			die "$label has no $name\n" if !defined $solver;

			# solvers may modify their input, so each part gets a fresh copy
			my @input = defined $parse ? $parse->([@$lines]) : ([@$lines]);
			my $answer = $solver->(@input);

			if (!defined $answer || $answer =~ /^\s*$/) {
				print "$label part $part: no answer\n";
				next;
			}

			if (defined $stdinLines) {
				print "$label part $part: $answer (piped input: not recorded or submitted)\n";
				next;
			}

			print recordAndSubmit($dbh, $year, $day, $part, $answer, $noSubmit);
		}
	}

	return;
}

# puzzles per year: 25 until 2024, 12 from 2025
sub daysInYear {
	my ($year) = @_;

	return $year >= 2025 ? 12 : 25;
}

# work out [year, day] targets from fetch's 0-2 optional arguments
sub fetchTargets {
	my @args = @_;

	die "fetch takes at most 2 arguments\n" if scalar @args > 2;

	if (scalar @args == 0) {
		my ($year, $month, $day) = easternToday();
		die "no puzzle today: puzzles are released in December\n" if $month != 12;

		return [$year, $day];
	}

	if ($args[0] eq 'all') {
		die "fetch all takes no other arguments\n" if scalar @args > 1;

		return map { my $year = $_; map { [$year, $_] } 1 .. daysInYear($year) } $firstYear .. currentYear();
	}

	for my $arg (@args) {
		die "not a number: $arg\n" if $arg !~ /^\d+$/;
	}

	my ($year, $day) = map { $_ + 0 } @args;

	die "year must be $firstYear or later: $year\n" if $year < $firstYear;

	if (!defined $day) {
		return map { [$year, $_] } 1 .. daysInYear($year);
	}

	die "day must be between 1 and " . daysInYear($year) . "\n" if $day < 1 || $day > daysInYear($year);

	return [$year, $day];
}

sub fetch {
	my @args = @_;

	my $force;
	GetOptionsFromArray(\@args, 'force' => \$force) or die "usage: $0 fetch [YEAR [DAY]] [--force]\n";

	my @targets = fetchTargets(@args);

	my $dbh = connectDB();
	my $session = session($dbh);
	die "no session cookie stored in aoc.sqlite\n" if !defined $session;

	my $downloads = 0;
	for my $target (@targets) {
		my ($year, $day) = @$target;

		my $label = sprintf('%d/%02d', $year, $day);

		if (!isUnlocked($year, $day)) {
			print "$label: not unlocked yet\n";
			next;
		}

		if (!$force && defined storedInput($dbh, $year, $day)) {
			print "$label: already stored\n";
			next;
		}

		sleep $fetchDelay if $downloads > 0;

		my $body = fetchInput($year, $day, $session);
		storeInput($dbh, $year, $day, $body);
		$downloads++;

		# a single day's input is shown as is, so stdout carries nothing else
		if (scalar @targets == 1) {
			print STDERR "$label: stored, " . length($body) . " bytes\n";
			print $body;
			next;
		}

		print "$label: stored, " . length($body) . " bytes\n";
	}

	return;
}

# work out (year, day) from problem's and input's arguments: none (today), or YEAR DAY
sub dayArgs {
	my ($command, @args) = @_;

	die "usage: $0 $command [YEAR DAY]\n" if scalar @args != 0 && scalar @args != 2;

	my ($year, $day);
	if (scalar @args == 0) {
		my $month;
		($year, $month, $day) = easternToday();
		die "no puzzle today: puzzles are released in December\n" if $month != 12;
	} else {
		for my $arg (@args) {
			die "not a number: $arg\n" if $arg !~ /^\d+$/;
		}

		($year, $day) = map { $_ + 0 } @args;
	}

	die "year must be $firstYear or later: $year\n" if $year < $firstYear;
	die "day must be between 1 and " . daysInYear($year) . "\n" if $day < 1 || $day > daysInYear($year);
	die sprintf("%d/%02d is not unlocked yet\n", $year, $day) if !isUnlocked($year, $day);

	return ($year, $day);
}

# always downloads, so a page saved before part 2 unlocked gets replaced
sub problem {
	my ($year, $day) = dayArgs('problem', @_);

	my $dbh = connectDB();
	my $session = session($dbh);
	die "no session cookie stored in aoc.sqlite\n" if !defined $session;

	my $html = fetchProblem($year, $day, $session);

	my $dir = sprintf('%d/%02d', $year, $day);
	for my $path ("$root/$year", "$root/$dir") {
		next if -d $path;
		mkdir $path or die "can't create $path: $!\n";
	}

	my $name = "$dir/problem.html";
	my $file = "$root/$name";
	open(my $fh, '>:raw', $file) or die "can't create $file: $!\n";
	print $fh $html;
	close $fh or die "can't write $file: $!\n";

	print "saved $name\n";

	return;
}

sub inputCommand {
	my ($year, $day) = dayArgs('input', @_);

	print input(connectDB(), $year, $day);

	return;
}

# work out (year, day, part) from submit's arguments: PART, or YEAR DAY PART
sub submitArgs {
	my @args = @_;

	die "usage: $0 submit [YEAR DAY] PART\n" if scalar @args != 1 && scalar @args != 3;

	for my $arg (@args) {
		die "not a number: $arg\n" if $arg !~ /^\d+$/;
	}

	my ($year, $day, $part);
	if (scalar @args == 1) {
		my $month;
		($year, $month, $day) = easternToday();
		die "no puzzle today: puzzles are released in December\n" if $month != 12;

		$part = $args[0] + 0;
	} else {
		($year, $day, $part) = map { $_ + 0 } @args;
	}

	die "year must be $firstYear or later: $year\n" if $year < $firstYear;
	die "day must be between 1 and " . daysInYear($year) . "\n" if $day < 1 || $day > daysInYear($year);
	die "part must be 1 or 2\n" if $part != 1 && $part != 2;
	die sprintf("%d/%02d is not unlocked yet\n", $year, $day) if !isUnlocked($year, $day);

	return ($year, $day, $part);
}

# the answer from stdin: one non-blank line, typed at a prompt or piped in
sub readAnswer {
	my ($year, $day, $part) = @_;

	if (-t STDIN) {
		printf STDERR '%d/%02d part %d answer: ', $year, $day, $part;
		my $line = <STDIN>;
		die "no answer given\n" if !defined $line;

		return $line;
	}

	my @lines = grep { /\S/ } <STDIN>;

	die "no answer given\n" if scalar @lines == 0;
	die "the answer must be a single line, got " . scalar(@lines) . "\n" if scalar @lines > 1;

	return $lines[0];
}

sub submit {
	my ($year, $day, $part) = submitArgs(@_);

	(my $answer = readAnswer($year, $day, $part)) =~ s/^\s+|\s+$//g;
	die "no answer given\n" if $answer eq '';

	my $dbh = connectDB();

	print recordAndSubmit($dbh, $year, $day, $part, $answer);

	return;
}

# check a session against the server, print what was found, and die if it doesn't work
sub verifySession {
	my ($dbh, $session) = @_;

	my $result = checkSession($session);

	die "couldn't check the session: $result->{'message'}\n" if !defined $result->{'valid'};
	die "session ..." . substr($session, -4) . " is not valid: $result->{'message'}\n" if !$result->{'valid'};

	print "session ..." . substr($session, -4) . " is valid\n";

	# inputs differ per account, so a mismatch means the session is for another account
	my $stored = storedInput($dbh, 2015, 1);
	if (!defined $stored) {
		print "no stored 2015 day 1 input to compare accounts with\n";
	} elsif ($stored eq $result->{'input'}) {
		print "same account as the stored inputs\n";
	} else {
		print "WARNING: this session's 2015 day 1 input differs from the stored one; it belongs to a different account than the stored inputs\n";
	}

	return;
}

sub sessionCommand {
	my @args = @_;

	my $new;
	GetOptionsFromArray(\@args, 'set=s' => \$new) or die "usage: $0 session [--set=KEY]\n";
	die "usage: $0 session [--set=KEY]\n" if scalar @args > 0;

	my $dbh = connectDB();

	if (!defined $new) {
		my $session = session($dbh);
		die "no session cookie stored in aoc.sqlite\n" if !defined $session;

		verifySession($dbh, $session);

		return;
	}

	$new =~ s/^\s*(?:session=)?|\s+$//g;
	die "the session key is empty\n" if $new eq '';
	die "the session key should be hex digits\n" if $new !~ /^[0-9a-f]+$/i;

	# checked before storing, so a bad key never replaces a working one
	verifySession($dbh, $new);

	setSession($dbh, $new);

	my $file = "$ENV{'HOME'}/.aoc";
	open(my $fh, '>', $file) or die "can't write $file: $!\n";
	print $fh "session=$new\n";
	close $fh or die "can't write $file: $!\n";
	chmod 0600, $file;

	print "stored in aoc.sqlite and ~/.aoc\n";

	return;
}

sub main {
	my ($command, @args) = @ARGV;

	if (!defined $command || $command eq 'help' || $command eq '-h' || $command eq '--help') {
		print usage();
		exit(defined $command ? 0 : 2);
	}

	if (!exists $commands{$command}) {
		print STDERR "unknown command: $command\n\n", usage();
		exit 2;
	}

	$commands{$command}->(@args);

	return;
}

main();
