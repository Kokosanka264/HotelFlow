# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

HotelFlow (Flutter package name `hotel_app`) is a local-first, single-PC desktop app for reservations and room availability at a small hotel. Windows is the primary target. It uses Flutter/Dart and an embedded SQLite database through the synchronous `sqlite3` package. The UI text and user-facing error messages are in **Polish**, so keep new UI strings in Polish. The project is an early prototype. The design docs live in `docs/`: `architecture.md`, `database.md`, `decisions.md` (the decision log), `issuses_to_solve.md` and `tasks.md`.

## Commands

```bash
flutter pub get
flutter run -d windows
flutter analyze                                   # lints: flutter_lints, platform dirs excluded
flutter test                                      # all tests
flutter test test/database_migrations_test.dart   # single file
flutter test test/database_migrations_test.dart --plain-name "migration V1 to V2"   # single test
```

## Architecture

**Startup** (`lib/main.dart`): `HotelFlow` waits on `DatabaseHelper.initialize()` and a 5-second minimum splash together, then shows `MainFrame`. If initialization fails, the app shows a Polish error screen.

**Navigation:** `MainFrame` holds `selectedIndex`. `SidebarPanel` reports clicks through callbacks, and `MainPanel` maps indexes 0–4 to Home, Rooms, Reservations, Calendar and Guests. Settings is a near-full-screen overlay opened from `MainFrame`, not a `MainPanel` index. Pages are rebuilt when you switch between them, so each panel reloads its own data.

**Layers:** `lib/Panels` (screens; some subfolders have spaces in their names, e.g. `Panels/Add Reservation/`, `Panels/Guest Panel/`), `lib/widgets`, `lib/models` and `lib/database`. All SQL lives in `lib/database` (the repositories and `DatabaseHelper`). There is no service layer: UI widgets often create repositories directly. Widgets that need to be testable, like `AddReservationPanel`, take optional repository parameters so tests can pass in fakes or subclasses.

**Database access:** `DatabaseHelper` holds a static singleton `Database` (`DatabaseHelper.database`, which throws if not initialized). The file is `hotel.db` in `getApplicationSupportDirectory()`. The README says the documents directory, but the code uses the support directory. Most repositories read `DatabaseHelper.database` directly. `GuestRepository` accepts an injected `database:`, which tests use with `sqlite3.openInMemory()`.

**Schema versioning** (in progress on the current branch):
- The version is stored in `PRAGMA user_version`. The target version is `DatabaseMigrations.currentDatabaseVersion`, and `DatabaseHelper.currentDatabaseVersion` mirrors it.
- An empty DB goes through `createTables()` + `seedRooms()` + validation + set version, all in one transaction. This creates the **current** schema directly; it does not replay migrations.
- An existing DB must be at version 1 or higher and no newer than the app. `DatabaseMigrations.runMigrations` then applies `migrations[v]` (v → v+1) one step at a time. Each step runs in its own transaction and is validated before and after.
- `DatabaseSchemaContract.forVersion(v)` (`database_schema.dart`) declares the expected columns, PKs, FKs, CHECKs and indexes for each version. `DatabaseValidator` checks the live DB against that contract using `sqlite_master` and PRAGMAs.
- **When changing the schema, update all of these together:** `createTables()`, a new migration entry, `currentDatabaseVersion`, and the contract for the new version. Also add migration and validation tests in `test/database_migrations_test.dart`, which builds V1/V2 schemas by hand.

**Full-text search:** the FTS5 virtual tables `guest_search` and `reservation_search` are derived data. They are rebuilt in full by `DatabaseHelper.rebuildSearchIndexes()`, which repositories call after every mutation of guests or reservations. Any new write path must do the same. `search_index_metadata.reservation_search_version` controls when `reservation_search` gets dropped and recreated.

## Domain rules (enforced in SQL and code)

- There are 24 fixed rooms seeded with `INSERT OR IGNORE`. Rooms 12 and 24 have capacity 4 and no extra bed. All other rooms have capacity 2 and allow an extra bed.
- Dates are stored as ISO `YYYY-MM-DD` text. Stays are the half-open interval `[check_in, check_out)`, so a new stay may start on another stay's checkout day. Availability uses a `NOT EXISTS` overlap query over the whole stay (`RoomRepository.getAvaliableRooms`). `ReservationRepository.areRoomsStillAvailable` re-checks availability before saving.
- A reservation is linked to its rooms through `reservation_rooms`, which stores a bed configuration and an extra-bed flag for each room (multi-room bookings).
- Money is stored as integer **grosze**. `pricing_settings` is a single row (`id = 1`) with defaults of 300/500/60 PLN. `reservations.total_grosze` is a historical snapshot and must not be recomputed when prices change.
- Foreign keys are on (`PRAGMA foreign_keys = ON`). Guests use `ON DELETE RESTRICT`, so a guest with reservations can't be deleted. `reservation_rooms` cascades when its reservation is deleted.

## Conventions

- Existing names keep their original spelling, e.g. `avaliable` and `issuses_to_solve.md`. Match the existing spelling instead of renaming as a side effect of other work.
- Never commit `hotel.db` or real guest data; the repository is public.
- Development follows the human-in-the-loop process in `docs/ai_development.md`. Make small, incremental changes the developer can review, and propose before making large refactors.

## UI/UX Design
- Windows desktop app built with Flutter + SQLite. All UI text is in Polish.
- Main users are older hotel staff/owner:
  - body text min. 16 px, headings 20–28 px
  - buttons and clickable areas min. 44 px high
  - high contrast (WCAG AA), never rely on color alone (always add text or an icon)
  - simple, plain-language labels; no jargon or abbreviations
  - predictable navigation: same layout on every screen, no hidden menus
- Visual direction: light blue, navy and white; clean minimalism; subtle animations only.
- Layout: left sidebar with icon + text for each section, clear selected state, main content on the right.
- All colors, fonts and spacing come from lib/theme/ — never hardcode them in widgets.

## Do not change during UI work
- Database logic, schema and migrations.
- Money is stored as integers in grosze — keep it that way; only format it as złoty for display.
- If a UI change seems to require touching any of the above, stop and ask first.