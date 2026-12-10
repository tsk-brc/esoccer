# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
bin/rails server              # Start dev server on localhost:6005 (port 3000 is avoided on purpose)
bin/ci                        # Run lint, security audits, and tests (same checks as CI)
bundle exec rspec             # Run all tests
bundle exec rspec spec/requests/players_spec.rb # Run single spec file
bin/rubocop                   # Lint
bin/rubocop -A                # Lint with auto-correct
bin/erb_lint --lint-all       # Lint ERB views (runs RuboCop with .rubocop.yml on the Ruby inside tags)
bin/rails db:setup            # Create dev + test DBs and load the schema (drops existing tables)
bin/rails db:migrate          # Run pending migrations
```

`config/database.yml` connects as `root` with no password over the socket `/tmp/mysql.sock`. The host comes from `DB_HOST` (default `localhost`); mysql2 uses the socket only when the host is `localhost`, so `DB_HOST=127.0.0.1` (or `db` in Docker) connects over TCP and keeps the per-environment database names. `DATABASE_URL=mysql2://root@127.0.0.1:3306` (no database name) also works, but then `db:setup` and `db:prepare` do not create the test database; run `bin/rails db:test:prepare`.

### Docker

`compose.yml` runs Rails (`web`, port 6005) and MySQL 8.4 (`db`, not published to the host). The source, CSVs and images are bind-mounted. The entrypoint removes a stale pid file and runs `bin/rails db:prepare`, which creates both the development and test databases.

```bash
docker compose up                               # Build, prepare DBs and start on localhost:6005
docker compose run --rm web rspec               # Run all tests in the container
docker compose run --rm web bin/ci              # Same checks as CI
docker compose build                            # Rebuild after changing the Gemfile
docker compose down -v                          # Remove containers and the MySQL volume
```

### Data import

Match CSVs, tournament CSVs and player images are gitignored, so a fresh clone has no data. Specs do not need them; they build records with FactoryBot.

```bash
for f in db/csv/tournaments/*.csv; do basename "$f" .csv | bin/rails import:tournaments_data; done
for f in db/csv/matches/*.csv; do basename "$f" .csv | bin/rails import:result_data && bin/rails insert:season_number; done
```

- Each import task reads one date (`YYYYMMDD`) from stdin and loads `db/csv/{matches,tournaments}/YYYYMMDD.csv`.
- `import:result_data` adds 7 hours to `match_date` to convert the source's times to JST, and stores the season/match numbers as 0.
- Importing a date twice duplicates its results (no unique key) and fails with `ActiveRecord::RecordNotUnique` for tournaments.
- Tournament CSVs for adjacent dates can repeat the same `[cup_name, season_number, rank]`. `Tournament.create!(list)` inserts row by row without a transaction, so such a file stops at the first repeated row: the rows before it are saved and the rows after it are not.
- `insert:season_number` runs for each player in `tournaments`, so import tournaments first. It skips a player entirely when their count of unnumbered matches (season number 0) is not a multiple of 24. Run it after each date of results: running it once after importing every date skips most players.

## Architecture

Rails 8.1 monolith on MySQL 8.4. No authentication. Server-rendered ERB with Sprockets; search via Ransack, pagination via Kaminari. Time zone is `Asia/Tokyo` and the default locale is `ja`.

### Domain Model

- **Result** — one row per match. The two players are stored side by side as `player1_*` and `player2_*` columns, so per-player stats must query both sides and add them up (hence the paired `player1_*` / `player2_*` scopes). `player{1,2}_season_number` (cool, 1–3) and `player{1,2}_season_match_number` (match, 1–8) are per side and stay 0 until `insert:season_number` runs.
- **Tournament** — standings per cup and season. Composite primary key `[cup_name, season_number, rank]`. Only `insert:season_number` reads it, to get the list of players.
- There are no associations, foreign keys or secondary indexes.

### Pages

- `/results` and `/results/search` render the same list: newest first, 20 per page.
- `/players` lists the PNG files in `app/assets/images/`. The file name without the extension is the player name.
- `/players/:player1_name` shows one player's stats. The param is the player's name whichever side they played on.
- The player page runs many `count`/`sum` queries (every cool × match). `spec/requests/players_spec.rb` pins every number on the page, so keep it passing when changing how the page is computed.

### Key Patterns

- `Result.ransackable_attributes` is an allowlist: the `q` params become query conditions as they are, so only add columns that the search form uses.
- `insert:season_number` numbers matches in the order MySQL returns them. The query has no `ORDER BY`, so it relies on primary key order, which is why CSVs must be imported oldest first. Adding indexes to `results` can change that order: add an explicit order to the task when touching either.
- The test environment uses `config.action_dispatch.show_exceptions = :rescuable`.
- RuboCop uses `plugins:` syntax (not `require:`). Applied migrations (`db/migrate/2022*`) are excluded from `Rails/NotNullColumn` and `Rails/BulkChangeTable`; do not rewrite them.
- Strings use single quotes unless they need interpolation or escapes (`Style/StringLiterals: single_quotes`). RuboCop also checks `bin/` and `db/schema.rb`. Rails dumps the schema with double quotes whenever migrations run (including `db:prepare` in Docker), so run `bin/rubocop -A db/schema.rb` after migrating. `bin/erb_lint` checks the Ruby in ERB views; nothing checks Ruby in `config/*.yml`, so use single quotes there by hand. erb_lint's `--autocorrect` can break multi-line `<% %>` blocks: check its diff.
- CI runs Brakeman without `--ensure-latest`, unlike `bin/brakeman`, so a new Brakeman release does not fail CI before Dependabot updates it.
