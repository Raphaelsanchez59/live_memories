# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Rails 8.1 app (Ruby 3.3.5, PostgreSQL) generated from the Le Wagon `devise` rails-template. Domain: live concerts — users browse events at concert halls, add them to a personal calendar, upload media from events, and like/review things.

## Commands

- `bin/setup` — install gems, prepare DB, start server (`--skip-server` to skip starting it)
- `bin/dev` — run the dev server
- `bin/rails db:migrate` / `bin/rails db:seed`
- `bin/rails jambase:export_seeds` — fetch real upcoming concerts from JamBase into `db/seeds/jambase_concerts.json` for the seeds (a few API calls; artists listed in `lib/tasks/jambase.rake`)
- `bundle exec rspec` — all specs (RSpec + FactoryBot + Faker; no Minitest). Single file: `bundle exec rspec spec/models/user_spec.rb`; single example: `bundle exec rspec spec/models/user_spec.rb:4`. Factories live in `spec/factories/` and `FactoryBot::Syntax::Methods` is included (`build(:user)`, `create(:user)`). Rails generators are configured to produce specs and factories, not fixtures. Specs refuse to run while migrations are pending.
- `bin/rubocop` — lint (config in `.rubocop.yml`; `test/`, `db/`, `config/`, `bin/` are excluded; max line length 120)
- `bin/brakeman`, `bin/bundler-audit`, `bin/importmap audit` — security checks
- `bin/ci` — runs the full local CI pipeline defined in `config/ci.rb` (setup, rubocop, audits, brakeman, tests, `db:seed:replant` in test env). Seeds must run cleanly in the test env.

## How to work with us (important)

This is a learning project (Le Wagon bootcamp): **help us code**.

- By default, do not write or modify application code directly. Explain the approach, then **propose** the code (snippets, steps, which files to touch).
- Before any change, say what you plan to do and why, and wait for our go-ahead. Only edit files when we explicitly ask you to.
- Explain the "why" behind Rails concepts and choices, keep proposals small and step by step, and point us to the relevant Rails guide when useful.
- When reviewing our code, point out problems and suggest fixes rather than silently rewriting it.
- Talk to us in French.

## Conventions

- **Language**: code, comments, and commit messages in English; all user-facing UI text in French.
- **Git**: never commit directly to `master`. One branch per feature, merged via Pull Request reviewed by the team. Use Conventional Commits for both branch names and messages: `feat/events-index`, `fix/...`, `chore/...`; `feat: add events index`.
- **Rails style (Le Wagon classic)**: RESTful controllers limited to the 7 standard actions, `resources` routes (nested where it makes sense, e.g. reviews/media under events), forms with `simple_form`, layout with Bootstrap classes. Add a Stimulus controller only when real interactivity is needed.
- **Design**: mobile first — the app is meant to be used on a phone at/after a concert. Build for small screens first, then add Bootstrap breakpoints for larger ones.
- **Colors & themes**: the app is dark (`data-bs-theme="dark"` on `<html>`) and each user picks a color theme (see "Color themes" in Architecture). Never hardcode colors. In SCSS (and `style=` attributes), use the theme's CSS variables: `var(--lm-accent)`, `rgba(var(--lm-accent-rgb), 0.12)`, `color-mix(in srgb, var(--lm-accent) 18%, var(--lm-background))` — not the Sass tokens (`$lm-green`), which are compiled once and can't change per theme. `--lm-accent` is the main color (green in the classic theme, violet in `violet_night`): use `--lm-success` for "J'y vais !"/confirmations. A gradient with a `color-mix()` inside needs `in srgb` (`linear-gradient(135deg in srgb, ...)`), otherwise the browser blends it in oklab and the colors shift. In views, use Bootstrap theme classes (`btn-primary`, `text-success`, `bg-surface`, `btn-lavender`...): they follow the theme too.
- **Reuse before creating**: before writing a partial or a style for a page, look in `app/views/shared/` and `app/assets/stylesheets/components/` (and `config/` for tokens and layout variables) for one that already does the job: a concert card or ticket, a page header, a list or grid, a back button, tabs... If one is close but not quite right, add an option (a local with a default, a `--modifier` class) to the shared one rather than copying it into the page's folder. Copies drift apart and give pages different styles (e.g. the profile once had its own ticket, `users/_ticket`, instead of `shared/_concert_ticket`). Same in controllers: check the concerns (`ConcertLists`...) before rewriting a query.
- **Gems before custom code**: before coding a feature from scratch (pagination, geocoding, file validation, search, authorization, markdown...), check the `Gemfile` for a gem that already does it (`pundit`, `pg_search`, `active_storage_validations`, `kramdown`...), then look for a well-known Rails gem (rubygems.org, The Ruby Toolbox, the gems used at Le Wagon). Propose it with its pros and cons (maintained? recent release? compatible with Rails 8? what it adds to the app) next to the hand-written option, and add it to the `Gemfile` only once we agree. Write it by hand when it fits in a few lines or the gem would be heavier than the need.
- **Page layout** (see "Page layout" in Architecture): views never add their own `.container` / `py-*` wrapper, and components (cards, partials) have no outer margin — spacing is handled by the parent (`.page-stack`, `.card-grid`).
- **Media**: `Media` will hold photos and videos stored on Cloudinary via Active Storage (`has_one_attached`), with `media_type` distinguishing photo/video.
- **Seeds** (`db/seeds.rb`): they run in development, in the test env (`db:seed:replant`, run by `bin/ci`) **and in production for the demo**, so they must work in all three. Any realistic source is fine: hand-written records, data generated with Faker (`faker` is in the main Gemfile group for that reason), real concerts from JamBase saved in `db/seeds/jambase_concerts.json` (refresh with `bin/rails jambase:export_seeds` when the dates are past) and imported through `EventImporter`, Cloudinary uploads (media, artist photos). Only constraints: no network call in the test env (no API call, no download, no Cloudinary: test uses local disk), and no live JamBase API call in the seeds (use the saved JSON). Seeds start by wiping the database: running them in production deletes every user's data.
- **Events** will be created by users (exact rules — ownership, who can edit — not decided yet; ask before assuming).

## Architecture

**Data model** (see `db/schema.rb`):

- `User` (Devise) has many `media`, `reviews`, `likes`, `calendars`, and `events` through `calendars`.
- `Event` belongs to a `ConcertHall`; `Artist`s join events via `EventArtist` (with a `headliner` boolean; unique per event/artist).
- Always display an event's name with **`event.title`** (artists, headliner first, e.g. "Marée Basse, Les Ombres"; else `events.name`, the JamBase event name of an imported concert; else the concert hall name). Never rebuild it in views with `artists.map(&:name)...`. When listing events, preload with `includes(event_artists: :artist)` to avoid N+1 queries.
- `Calendar` is the user↔event join (a user's saved events; unique per user/event).
- `Like` (`likeable`) and `Review` (`reviewable`, `rating`, `comment`) are **polymorphic** — they can attach to any model.
- Model `Media` maps to the `media` table (note the singular/plural: `has_many :media`).
- **No duplicates** in `artists`, `concert_halls`, `events`: `Artist` and `ConcertHall` include `NameKeyable` (normalized `name_key`: no accents, case, punctuation or leading article, so "L'Impératrice" = "Imperatrice"; unique index, per zip code for halls; `same_name_as` scope). Imported records also keep their `jambase_id` (unique). One event per hall and per day. Never create these records from external data by hand: go through `EventImporter`.
- `Artist` `has_one_attached :photo`: JamBase press photo, see "External concerts".

**Auth**: `ApplicationController` runs `authenticate_user!` globally — every new controller requires login unless it calls `skip_before_action :authenticate_user!` (as `PagesController#home` does). It also permits extra Devise sign-up/update params (`nickname`, `address_street/zip/city/country`), which are profile columns on `users`.

**Front end**: server-rendered ERB with Bootstrap 5 + `simple_form` (Bootstrap wrappers) and Font Awesome. Styles are SCSS via Sprockets/sassc-rails (`app/assets/stylesheets/application.scss` imports `config/`, `components/`, `pages/` partial folders — add new partials to the matching `_index.scss`). JS uses importmap + Hotwire (Turbo, Stimulus controllers in `app/javascript/controllers`). Shared partials (`_navbar`, `_flashes`, `_searchbar`, event cards) live in `app/views/shared`.

**Detail pages (artist, concert hall)** share the same pieces, reuse them for a new detail page:

- `shared/_hero` — page header (`.hero`): photo with the title on top, or a compact gradient banner with an icon without photo (locals `title`, `icon`, optional `photo`, `chip`, `subtitle`). Buttons under it go in `.hero-actions` (`.hero-actions__main` = full width on mobile).
- `shared/_concert_ticket` — a concert as a ticket (date block, title, details, "Dans mon calendrier"), inside a `.concert-tickets` list (`--past` for past concerts). `spotlight: true` puts the next upcoming concert on a full row with a green tint, like the home's spotlight event card. Also used by the home and the user profile (`users/_concert_list`).
- The `ConcertLists` controller concern: `load_concerts(events)` sets `@upcoming_events`, `@past_events` (most recent first) and `@my_event_ids` (one query).

**Page layout** (`app/assets/stylesheets/components/_page.scss`, values in the "Layout" section of `config/_bootstrap_variables.scss`): the layout wraps every view in `<main class="page">` — same max width (1140px), side margins (20px mobile / 32px from md) and top/bottom padding on every page, so content does not move between pages. The navbar inner wrapper uses `.page-container`, so the logo lines up with the content. Building blocks:

- `.page-stack` — vertical list of `<section>`s with a constant gap; to add a block to a page (e.g. the home), add a new `<section>` child, without margins on the partial.
- `.section-title` — title of a section (`<h2>`); `.page-header` — page `<h1>` with an optional action button on the right.
- `.card-grid` — responsive card grid: 1 column on mobile, then as many 280px+ columns as the available width allows from md (so it adapts inside a narrower column too).
- `.page-columns` — two columns from lg: `.page-columns__main` (left) + `.page-columns__aside` (right, 380px, sticky under the navbar); below lg a vertical stack in HTML order (e.g. home: calendar aside first, so it comes before the concerts on mobile).
- Sass gotcha: never use CSS `min()`/`max()`/`clamp()` with mixed units (`min(280px, 100%)`, `min(92dvh, 860px)`) — libsass evaluates them as Sass functions and the build fails. `unquote("min(...)")` or `#{...}` is **not** a fix: it passes in development, but in production `assets:precompile` re-reads the compiled CSS with the Sass compressor, sees a bare `min()` and fails ("Incompatible units"), which breaks the Heroku deploy. Write it with plain properties instead: `height: 92dvh; max-height: 860px;` for `min()`, `min-width`/`min-height` for `max()`.
- After changing styles, check the production build before deploying: `RAILS_ENV=production SECRET_KEY_BASE_DUMMY=1 bin/rails assets:precompile`, then `bin/rails assets:clobber` (otherwise the compiled `public/assets` masks your CSS changes in development).
- `.page-narrow` — 720px column, left-aligned, for long text and forms (articles).
- `content_for :page_class, "..."` adds classes to `<main>` for a page that really needs it.
- CSS variables `--lm-gutter`, `--lm-page-padding-y`, `--lm-stack-gap` are available to components (e.g. the visitor welcome page uses them to fill exactly one screen).
- Back links go at the top of the page as a small button (`btn btn-sm btn-outline-secondary mb-3`, "Retour"), not as a sticky bar.

**Home (signed in)**: "Maintenant / Aujourd'hui" card (mobile), then `.page-columns`: the user's concerts (`current_user.events.spotlight_and_others`, the next upcoming one highlighted) and the mini calendar (`shared/_mini_calendar`, month via `?month=YYYY-MM` in a Turbo Frame, days with one of the user's concerts highlighted).

**Navbar & visitors**: the navbar is rendered only for signed-in users (below lg: a logo header at the top, `.mobile-header`, and an Instagram-like tab bar fixed at the bottom with 4 icons, Accueil / Explorer / Newsletter / Profil, no searchbar — the Explorer tab opens the search page; on the day of one of the user's concerts the bar also shows the concert's name above the icons and, in the center, its start time, then a REC button from 1h before (`NowCardHelper`) that opens the in-app camera, `shared/_camera` + Stimulus `camera` on the `<nav>`, photos saved as drafts; from lg: sticky at the top with logo, searchbar and links; no logout in the navbar: it is at the top of the user's own profile, `users/_header`); `body.has-navbar` reserves its space. Visitors get the welcome page (`pages/_welcome`) on home and can use search (`SearchController#index`/`suggestions` skip authentication); show pages require login.

**I18n**: default locale is `:fr` with fallback to `:en` (`config/application.rb`). Devise messages are in `config/locales/devise.fr.yml`; Rails validation messages are still English (no `rails-i18n` gem yet).

**External concerts (JamBase Data API v3)**: the searchbar suggestions (while typing) search Live Memories only; JamBase (`JambaseClient`, upcoming concerts in France) is queried only by the search page with `external=1`, sent for signed-in users when they press Enter in the searchbar (hidden field) or click "Chercher d'autres concerts" (suggestions, search page, artist and concert hall pages). "Voir tous les résultats Live Memories" opens the search page without it. Adding one of these concerts to a calendar imports it with `EventImporter` (hall, artists, event, dedup rules above), then `AttachArtistPhotoJob` downloads the artists' photos in the background (only from `www.jambase.com`; JamBase's default placeholder image is ignored). Key `JAMBASE_API_KEY` in `.env` (each developer has their own). Free plan: 1,000 calls/month, non-commercial, "Concert data by JamBase" credit with `rel="nofollow"` links required. `JambaseClient` never raises (returns `[]`/`nil` and logs `[JamBase]`). Specs must never call the API or download images: stub `JambaseClient` / the HTTP call (dotenv also loads `.env` in tests).

**Color themes**: `users.theme` (enum `classic` / `backstage` / `violet_night`, default `classic`) is put on `<body data-lm-theme="...">` by the layout — on the body, not `<html>`, because Turbo replaces the body on each visit but keeps `<html>`. Users choose it on their own profile, at the bottom of the profile card (`users/_theme_picker`: one `button_to` per theme, each preview has its own `data-lm-theme` so it shows that theme's colors; `UsersController#theme`; labels in `ThemesHelper`). The colors of each theme are the `$lm-themes` map of `config/_colors.scss` (palette + roles: `heading`, `card`, `card-border`, `search-*`, `tab-*` for the active tab of `.nav-pills`); `config/_themes.scss` turns each theme into `--lm-*` CSS variables and recomputes Bootstrap's colors for it (`--bs-*` variables, buttons, form focus, nav-pills... with Bootstrap's own functions; the classic values come from `config/_bootstrap_variables.scss`, keep both in sync). To add a theme: a map in `$lm-themes` with every key, its name in the `User` enum and in `ThemesHelper::THEME_LABELS`. Check a new component in every theme.

**Storage**: Active Storage uses **Cloudinary in development and production** (credentials via `.env` / `CLOUDINARY_URL`, loaded by dotenv-rails); test uses local disk.

**Background/infra**: Solid Queue, Solid Cache, Solid Cable (DB-backed); deployment via Kamal (`config/deploy.yml`, `.kamal/`).
