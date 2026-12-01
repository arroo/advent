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
Phase 1a (storage) is built first; Phase 1b (submission) comes later.

### Decisions

- One database, `aoc.sqlite` at the repo root (`$ENV{AOC_DB}` overrides).
  It is gitignored, so it can hold inputs and the session cookie.
- Readable with the `sqlite3` CLI (`apt install sqlite3`) and used from Perl
  through `DBD::SQLite`.
- Every distinct answer per year/day/part is stored once; re-running only
  bumps a counter.
- Sample runs are never stored. A run is "real" only when the input read
  from stdin matches the stored input for that day.
- Submission (1b) will be on by default (`--no-submit` to skip), and only for
  answers never submitted before. Once a part has a correct answer, nothing
  more is submitted for it.
- On a cooldown, record the answer, print it, and exit. No waiting.
- The session cookie lives in the database's `cookies` table. `~/.aoc` is kept
  in sync for now (used by `today_input.sh`); it is imported when the schema is
  first set up.
- `aoc.base.sqlite` is a byte-identical 2021 copy of `aoc.sqlite`; nothing uses
  it, so it can be deleted.

### Schema (version 1, tracked with `PRAGMA user_version`)

```sql
CREATE TABLE cookies (            -- existing table, kept
    key   TEXT PRIMARY KEY NOT NULL,
    value TEXT NOT NULL
);

CREATE TABLE inputs (
    year       INTEGER NOT NULL,
    day        INTEGER NOT NULL,
    body       TEXT    NOT NULL,
    fetched_at TEXT    NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%SZ', 'now')),
    PRIMARY KEY (year, day)
) STRICT;

CREATE TABLE attempts (
    id           INTEGER PRIMARY KEY,
    year         INTEGER NOT NULL,
    day          INTEGER NOT NULL,
    part         INTEGER NOT NULL CHECK (part IN (1, 2)),
    answer       TEXT    NOT NULL,
    first_seen   TEXT    NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%SZ', 'now')),
    last_seen    TEXT    NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%SZ', 'now')),
    runs         INTEGER NOT NULL DEFAULT 1,
    submitted_at TEXT,             -- NULL = never submitted (1b)
    verdict      TEXT CHECK (verdict IN
                   ('correct','wrong','too_high','too_low','wait','wrong_level','already_done')),
    wait_until   TEXT,             -- end of the server's cooldown (1b)
    response     TEXT,             -- server message, for debugging (1b)
    UNIQUE (year, day, part, answer)
) STRICT;

-- views for the CLI: `status` (one row per year/day/part: solved, answer,
-- distinct answers, submissions) and `bounds` (known too_low/too_high limits)
```

### Phase 1a: storage (done)

1. **`AOC::DB`** (replaces `advent.pl`)
   - `connect`: opens the DB, sets `busy_timeout` so an open CLI session
     doesn't break runs, and creates/migrates the schema.
   - `session` / `setSession`: read and write the cookie.
   - `storedInput` / `storeInput`.
   - `recordAttempt(year, day, part, answer)`: insert, or bump `runs` and
     `last_seen` if this answer was seen before. Returns the row.
2. **Getting the input** (`AOC::DB::input`): use the stored copy, else import
   `input` from the day directory, else download it with the session cookie
   (User-Agent `github.com/arroo/advent`).
3. **`AOC::Base::main`**
   - Prints the solution first, exactly as before.
   - Works out year/day from the directory (`…/YYYY/DD`).
   - Compares stdin with the stored input; if they match, records the attempt
     and prints a one-line status on stderr. Sample runs print nothing extra.
   - Database or network errors become a warning; they never stop the
     solution from printing.
4. **Tests** in `t/db.t` against a temporary database.

### Phase 1b: submission (mostly done)

- [x] `AOC::Client` (core perl only: `HTTP::Tiny`, falling back to the `curl`
  program when SSL modules aren't installed):
  - `fetchInput(year, day, session)`, used by `AOC::DB::input`.
  - `submitAnswer(year, day, part, answer, session)` returns
    `{verdict, wait_seconds, message}` via `parseResponse`. Verdicts:
    `correct`, `wrong`, `too_high`, `too_low`, `wait`, `wrong_level`, or undef
    when the page isn't recognised.
  - Old `submit` / `getPuzzle` / `parseResponse` and the LWP / HTML::Parser
    imports removed from `AOC::Utils`.
  - Tests in `t/client.t` (parsing, plus both transports against a local fake
    server).
- [x] `advent.pl run [YEAR [DAY [PART]]] [--no-submit]` / `advent.pl run all`
  loads `YEAR/DD/Solve.pm` day modules, solves with the stored (or downloaded)
  input, records each answer, and submits unless `--no-submit`. Skips, saying
  why, when:
  - the part already has a `correct` answer,
  - this answer was already submitted,
  - a cooldown is still running (`wait_until` in the future, any puzzle),
  - a numeric answer is outside known `too_high` / `too_low` limits.
  Days not yet unlocked (midnight US Eastern) are skipped.
- [x] A `wait` verdict clears `submitted_at`, since the server never judged the
  answer.
- [x] Tests in `t/advent.t` (against a fake server and a temporary database).
- [ ] Old-style `solve.pl` runs (2015-2025) still only record; they don't
  submit.
- [x] `advent.pl submit [YEAR DAY] PART` reads one answer from stdin (piped
  or typed at a prompt), records it and submits it with the same skip rules
  as `run`. For puzzles whose answer comes from reading output.
- [x] `advent.pl session [--set=KEY]` checks the stored session (or KEY) by
  downloading 2015 day 1's input, and warns if it belongs to a different
  account than the stored inputs. `--set` stores KEY in aoc.sqlite and
  `~/.aoc` only if it works.
- [x] `advent.pl fetch [YEAR [DAY]] [--force]` / `advent.pl fetch all`
  downloads inputs into aoc.sqlite (10s apart, stored ones skipped unless
  `--force`). All 2015-2025 inputs are stored.
- [ ] Delete `today_input.sh` and drop `~/.aoc` (the session then lives only in
  aoc.sqlite).
- Note: the server sends the same "not solving the right level" message for a
  locked part 2 and an already-solved part, so `already_done` is never
  produced by the parser.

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

## Phase 4: Library tidy-ups (done)

- [x] **Load threads only where needed.** Removed `use threads` /
  `threads::shared` and the `:shared` variables from `AOC::Base`,
  `AOC::Utils` and `AOC::Text`. Solutions that use threads load them
  themselves (`2023/13`, `2025/01/shader.pl`).
- [x] **Merge the `*While` functions.** Added
  `walkWhile($x, $y, [$dx, $dy], $cond)`; the eight direction functions are
  now one-line wrappers, so existing solutions still work.
- [x] Removed the duplicate `use Data::Dumper` in `AOC::Utils`.
- [x] Fixed `AOC::Algorithms`: `AStar` and `dijkstra` are implemented
  (neighbours-callback graphs, binary heap), plus `reconstructPath`.
- [x] Fixed `AOC::Parallel`: `parallelProcess` runs items in threads with a
  concurrency limit; `parallelReduce` is a parallel `reduceFn`. This is the
  only library module that loads `threads`.
- [x] Tests in `t/algorithms.t` and `t/parallel.t` (`prove -l t/`).

## Open questions

- None right now. Resolved: submission is on by default (`--no-submit` to
  skip); inputs are cached in SQLite, with existing `input` files imported on
  first use.
