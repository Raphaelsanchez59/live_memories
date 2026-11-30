# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Rails 8.1 app (Ruby 3.3.5, PostgreSQL) generated from the Le Wagon `devise` rails-template. Domain: live concerts — users browse events at concert halls, add them to a personal calendar, upload media from events, and like/review things.

## Commands

- `bin/setup` — install gems, prepare DB, start server (`--skip-server` to skip starting it)
- `bin/dev` — run the dev server
- `bin/rails db:migrate` / `bin/rails db:seed`
- `bin/rails test` — all tests (Minitest); single file: `bin/rails test test/models/event_test.rb`; single test: `bin/rails test test/models/event_test.rb:12`
- `bin/rails test:system` — Capybara/Selenium system tests
- `bin/rubocop` — lint (config in `.rubocop.yml`; `test/`, `db/`, `config/`, `bin/` are excluded; max line length 120)
- `bin/brakeman`, `bin/bundler-audit`, `bin/importmap audit` — security checks
- `bin/ci` — runs the full local CI pipeline defined in `config/ci.rb` (setup, rubocop, audits, brakeman, tests, `db:seed:replant` in test env). Seeds must run cleanly in the test env.

## Architecture

**Data model** (see `db/schema.rb`):
- `User` (Devise) has many `media`, `reviews`, `likes`, `calendars`, and `events` through `calendars`.
- `Event` belongs to a `ConcertHall`; `Artist`s join events via `EventArtist` (with a `headliner` boolean; unique per event/artist).
- `Calendar` is the user↔event join (a user's saved events; unique per user/event).
- `Like` (`likeable`) and `Review` (`reviewable`, `rating`, `comment`) are **polymorphic** — they can attach to any model.
- Model `Media` maps to the `media` table (note the singular/plural: `has_many :media`).
- Most models currently declare only `belongs_to`; inverse `has_many` associations and validations still need adding on `Artist`, `ConcertHall`, `Event`.

**Auth**: `ApplicationController` runs `authenticate_user!` globally — every new controller requires login unless it calls `skip_before_action :authenticate_user!` (as `PagesController#home` does). It also permits extra Devise sign-up/update params (`nickname`, `address_*`) that do **not** yet exist as columns on `users`.

**Front end**: server-rendered ERB with Bootstrap 5 + `simple_form` (Bootstrap wrappers) and Font Awesome. Styles are SCSS via Sprockets/sassc-rails (`app/assets/stylesheets/application.scss` imports `config/`, `components/`, `pages/` partial folders — add new partials to the matching `_index.scss`). JS uses importmap + Hotwire (Turbo, Stimulus controllers in `app/javascript/controllers`). Shared partials (`_navbar`, `_flashes`) live in `app/views/shared`.

**Storage**: Active Storage uses **Cloudinary in development and production** (credentials via `.env` / `CLOUDINARY_URL`, loaded by dotenv-rails); test uses local disk.

**Background/infra**: Solid Queue, Solid Cache, Solid Cable (DB-backed); deployment via Kamal (`config/deploy.yml`, `.kamal/`).
