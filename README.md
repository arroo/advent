# advent

[Advent of Code](https://adventofcode.com) solutions in Perl, plus tooling that
downloads inputs, records answers and submits them.

## Setup

- Perl 5.38 with `DBI` and `DBD::SQLite` (`apt install libdbd-sqlite3-perl`).
  Everything else is core Perl. HTTPS uses `HTTP::Tiny` when
  `IO::Socket::SSL` is installed, otherwise the `curl` program.
- Store your session cookie (the `session` cookie from adventofcode.com in your
  browser) and check it works:

  ```
  ./advent.pl session --set=<session cookie>
  ```

- Add the repo to your `PATH` to run `advent.pl` from anywhere.
- Set a User-Agent with contact details, as the Advent of Code author asks of
  automated tools:

  ```
  export AOC_USER_AGENT='github.com/arroo/advent by <your email>'
  ```

## Daily use (2026 onwards)

Each day is a module at `YEAR/DD/Solve.pm` declaring `package AOC::YEAR::DD::Solve;`
with `partOne` and `partTwo` subs. Each takes the input as an array ref of
lines and returns the answer, or `undef` when there is no answer yet. A day can
optionally define `parse`, whose result is passed to the parts instead.

```
./advent.pl setup [YEAR] [DAYS]             # create YEAR/DD/Solve.pm stubs (default: this year, 12 days)
./advent.pl run [YEAR [DAY [PART]]]         # solve with the real input, record and submit answers
./advent.pl run all                         # every year that has day modules
./advent.pl run YEAR DAY [PART] < FILE      # solve piped input (e.g. a sample): nothing recorded or submitted
./advent.pl fetch [YEAR [DAY]] [--force]    # download inputs into aoc.sqlite (one day: also printed as is)
./advent.pl problem [YEAR DAY]              # save the puzzle page (part 2 too once unlocked) to YEAR/DD/problem.html
./advent.pl input [YEAR DAY]                # print the input as is
./advent.pl submit [YEAR DAY] PART          # submit an answer read from stdin (piped or typed)
./advent.pl session [--set=KEY]             # check (or replace) the session cookie
./advent.pl help
```

With no year/day, commands use today's puzzle; puzzles unlock at midnight US
Eastern.

`run` and `submit` only submit when it can still help. They skip, and say why,
when:

- the part is already solved,
- that exact answer was already submitted,
- a cooldown from an earlier wrong answer is still running,
- a numeric answer is outside the known too-high/too-low limits.

Use `run --no-submit` to only record.

On a terminal, `run` and `submit` colour the answer green when it matches the
known correct answer and red when it is known to be wrong (another answer is
correct, or the server rejected this one). Set `AOC_NO_COLOUR` (or `NO_COLOR`)
to turn this off; output that is piped or redirected is never coloured.

Samples go next to the module, as `YEAR/DD/sample` (`sample2` and so on when
a puzzle has more than one); `sample*` is gitignored. Piping one into `run`
solves it without touching aoc.sqlite or the server:

```
advent.pl run 2026 1 < 2026/01/sample
```

`submit` is for puzzles whose answer comes from reading output (letters drawn in
a grid, for example):

```
perl draw.pl | ./advent.pl submit 2026 10 2
```

## Earlier years (2015-2025)

Each day folder has a `solve.pl` that passes its solvers to `AOC::Base::main`.
Input comes from stdin, and the part from the first argument (`1`, otherwise
part 2):

```
cd 2023/13
perl solve.pl 1 < sample
```

When the input matches the day's real input, the answer is recorded in
`aoc.sqlite` but not submitted. These scripts find `lib/AOC` through
`PERL5LIB` (a `~/lib/AOC` symlink to this repo's `lib/AOC`).

## aoc.sqlite

`aoc.sqlite` sits at the repo root and is not in git; set `AOC_DB` to use
another file. It holds:

- `cookies`: the session cookie,
- `inputs`: every day's input,
- `attempts`: every distinct answer per year/day/part, with its submission
  verdict.

The `status` view summarises each part, and `bounds` shows known
too-high/too-low limits:

```
sqlite3 aoc.sqlite 'select * from status where year = 2026'
```

## Library

`lib/AOC/` holds shared helpers: grids and directions (`Base`), list and hash
utilities (`Utils`), math, text, sequences, Game of Life, images, A* and
Dijkstra (`Algorithms`), and threads (`Parallel`). `DB` and `Client` hold the
database and adventofcode.com code.

## Tests

```
prove -l t/
```

The tests use temporary databases and local fake servers. While tests run,
`AOC::Client` refuses to contact adventofcode.com.

## Environment

| Variable | Purpose |
| --- | --- |
| `AOC_USER_AGENT` | User-Agent header sent to adventofcode.com |
| `AOC_DB` | database file (default `aoc.sqlite` at the repo root) |
| `AOC_BASE` | server address (default `https://adventofcode.com`; tests point it at a fake server) |
| `AOC_YEAR`, `AOC_DAY` | override the year/day that `solve.pl` scripts work out from their folder |
