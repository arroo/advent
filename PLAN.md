# Improvement Plan

Findings from a review of the repo, with proposed changes. Phase 1 is the main
goal: making solutions get stored in SQLite and submitted automatically.

## Current state: why store/submit doesn't work

### `advent.pl` (database half)

- **Can't start.** `perl advent.pl` fails with `Can't locate DBI.pm`. Neither
  `DBI` nor `DBD::SQLite` is installed.
- **Never stores anything.** `main` connects and calls `EnsureSchema`, which only
  prints whether a `cookies` table exists. No tables are created and no
  solutions are written.
- **`nothing()` is dead and broken.** `$dbh` is never set, `"tables"` is a
  sqlite3 shell command rather than SQL, and it calls `$dbh->execute` where it
  should call `$sth->execute`.
- **Relative DB path.** `'aoc.sqlite'` is resolved against the current
  directory. Solutions run from `YYYY/DD/`, so each puzzle folder would get its
  own empty database.
- **Stale cookie.** `aoc.sqlite` and `aoc.base.sqlite` each hold only a
  `cookies` table with one 96-character `session` value from 2021. The current
  `~/.aoc` has a 128-character token, so the stored one is likely expired.

### `submit` in `lib/AOC/Utils.pm` (upload half)

- **Never called.** Nothing calls `submit`. `getPuzzle` isn't exported or
  called either.
- **Cookie gets doubled.** `~/.aoc` already starts with `session=`, and `submit`
  adds another `session=`, so the server would get `session=session=…`.
- **Reports nothing.** Every response branch (right, wrong, too recent, already
  done) is empty. `parseResponse` creates an `HTML::Parser` with no handlers.
- **`getPuzzle` is unfinished.** It checks `$@` without an `eval`, ignores the
  response, and returns nothing.
- **No User-Agent.** The Advent of Code author asks automated tools to send a
  User-Agent with contact info.
- **Answer isn't URL-encoded.** Harmless for numbers, wrong for text answers.

## Phase 1: Store and submit solutions

`AOC::Base::main` already runs every solution, so the feature goes there.

1. **Dependencies**
   - Install `DBI` and `DBD::SQLite` (`apt install libdbd-sqlite3-perl`).
   - Add a `cpanfile` listing `DBI`, `DBD::SQLite`, `LWP::UserAgent`,
     `LWP::Protocol::https`, `HTML::Parser`, `URI::Escape`.

2. **New module `AOC::DB`** (replaces `advent.pl`)
   - Fixed path: `$ENV{AOC_DB}`, otherwise `aoc.sqlite` at the repo root.
   - Create the schema on connect:

     ```sql
     CREATE TABLE IF NOT EXISTS answers (
         year         INTEGER NOT NULL,
         day          INTEGER NOT NULL,
         part         INTEGER NOT NULL,
         answer       TEXT    NOT NULL,
         verdict      TEXT,      -- correct | wrong | too_high | too_low | wait | already_done | NULL (not submitted)
         wait_seconds INTEGER,
         created_at   TEXT    NOT NULL DEFAULT (datetime('now')),
         submitted_at TEXT
     );
     CREATE TABLE IF NOT EXISTS inputs (
         year       INTEGER NOT NULL,
         day        INTEGER NOT NULL,
         body       TEXT    NOT NULL,
         fetched_at TEXT    NOT NULL DEFAULT (datetime('now')),
         PRIMARY KEY (year, day)
     );
     ```

   - Functions: `recordAnswer`, `recordVerdict`, `isSolved(year, day, part)`,
     `priorVerdict(year, day, part, answer)`, `boundsFor(year, day, part)`
     (the tightest known too-high/too-low limits).
   - Drop the `cookies` table and the two existing `.sqlite` files once the new
     DB is in place. `~/.aoc` stays the only place the session cookie lives.

3. **Fix the HTTP code in `AOC::Utils`** (or move it to a new `AOC::Client`)
   - Read the session from `~/.aoc` (or `$ENV{AOC_SESSION}`) and send it as-is
     in the `Cookie` header.
   - Set a User-Agent, e.g.
     `github.com/<user>/advent by <contact>`.
   - URL-encode the answer.
   - `submit` returns a parsed result:
     `{ verdict => ..., wait_seconds => ..., message => ... }`.
     Parse `<article>` text with regexes for "right answer", "not the right
     answer" (+ "too high" / "too low"), "answer too recently" (+ wait
     duration), and "already complete it". Remove `parseResponse`.
   - Finish `getPuzzle`: cache in the `inputs` table, return the cached copy
     when present, and write `input` in the day directory.

4. **Wire it into `AOC::Base::main`**
   - Work out year/day from the current directory (`…/YYYY/DD`), with
     `AOC_YEAR` / `AOC_DAY` overrides.
   - Always record the answer locally after printing it.
   - Submit only when asked (`--submit` flag or `AOC_SUBMIT=1`), so sample runs
     are never uploaded.
   - Before submitting, skip and say why if:
     - the part is already marked correct,
     - this exact answer was already rejected,
     - the answer is outside known too-high/too-low limits.
   - Print the verdict. On a wait response, show how long to wait.
   - Use `Getopt::Long` for the part number and `--submit` instead of reading
     `$ARGV[0]` directly.

5. **Replace `today_input.sh`** with a `bin/fetch` script that calls
   `getPuzzle` (keeps the same `year`/`day` env overrides).

6. **Verify**
   - Unit tests for response parsing against saved HTML samples.
   - Unit tests for the "skip submit" rules using a temporary DB.
   - One manual end-to-end run on a solved puzzle (should report
     `already_done` without a new submission).

## Phase 2: Repo cleanup

- Remove `2021/15/nytprof/` (3.8 MB of profiler output) and add `nytprof*` to
  `.gitignore`.
- Trim `.gitignore`: most of it is a Go/vim template.
- Add `*.mp4` to `.gitignore` before committing `2025/`
  (`2025/01/output-golang.mp4` alone is 6 MB).
- Untrack `2016/22/input2` and ignore `input*`. Advent of Code asks people not
  to publish inputs.
- Branches: each year is on its own branch, but `2019/` and `2025/` sit
  untracked on `2023`, mixed with uncommitted `lib/AOC` changes. Commit the lib
  changes, then move everything onto `master` so the shared library stops
  drifting between branches.

## Phase 3: Developer experience

- **Self-contained library path.** Replace the `~/lib/AOC` symlink +
  `PERL5LIB` setup with `use FindBin; use lib "$FindBin::Bin/../../lib";` in
  solutions.
- **`bin/new-day` scaffold.** Creates `YYYY/DD/`, copies a `solve.pl` template
  that calls `main(\&one, \&two, \&parse)`, and fetches the input.
- **Tests for `lib/AOC`.** Add `t/*.t` covering shared helpers (`parseGrid`,
  `reduce`, `groupByBlankLine`, `transpose`, …) and run with `prove -l`.
- **README.** Document the `~/.aoc` format, setup, how to run a day, and how to
  submit.

## Phase 4: Library tidy-ups

- **Load threads only where needed.** `slurp` builds a `:shared` array and
  every module loads `threads`, which slows every run. Keep threads in
  `AOC::Parallel` only.
- **Merge the `*While` functions.** The eight direction functions in
  `AOC::Base` can become one `walkWhile($x, $y, [$dx, $dy], $cond)`, with the
  old names kept as thin wrappers so existing solutions still work.
- Remove the duplicate `use Data::Dumper` in `AOC::Utils`.

## Open questions

- Should solutions stay split by year branch, or move to `master`?
- Submit opt-in via `--submit` flag, env var, or both?
- Keep cached inputs only in SQLite, only as `input` files, or both?
