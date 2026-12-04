# another task manager

A Flutter **web-only** personal planner connected to the Go ATM API and PostgreSQL. Yearly goals, monthly outcomes, a weekly calendar, and Today’s list/calendar share server-backed tasks.

## Launch both apps

The Go source defaults to `~/src/private-source/atm`. Set `ATM_BACKEND_ROOT` if your checkout lives elsewhere. Docker Desktop must be running.

In one terminal:

```sh
./scripts/start-backend
```

In another:

```sh
./scripts/start-flutter
```

- Flutter: <http://localhost:8080>
- Go API: <http://127.0.0.1:5100/api/v1/goals>
- Readiness: <http://127.0.0.1:5100/health/ready>

`start-backend` creates or resumes the isolated `atm-flutter-postgres` container on **127.0.0.1:55432**, with the named `atm-flutter-postgres` volume. It applies the existing Go schema migrations only when initializing an empty database. Local credentials are generated into ignored `.runtime/*.env` files with owner-only permissions; keep these files to reconnect to the same database. Existing PostgreSQL containers and Supabase data are not used or modified.

When the backend adds migrations later, apply the new files to this development database explicitly. The script does not guess how to upgrade an existing schema.

The app has `/login` and `/register` pages. Registration calls `POST /users`, then `POST /sessions` to sign in. All planner requests use the returned bearer token. Tokens are kept in browser session storage so reloads in the same tab retain sign-in; sign-out clears the token locally, as required by the backend's stateless logout contract. A protected request returning 401 clears the session and returns to login, preserving the requested page. Passwords must be 12–72 UTF-8 bytes. No refresh token is issued.

The Go API must have its account schema and JWT signing key configured; follow the backend checkout's setup instructions. Local CORS allows `http://localhost:8080` and `http://127.0.0.1:8080`. Both development services bind to loopback.

To stop the apps, press Ctrl+C in their terminals. To stop PostgreSQL without deleting data:

```sh
docker stop atm-flutter-postgres
```

## Current backend flows in Flutter

- **Goals:** create, list, view, edit, delete, change year/month planning period, and change between yearly/monthly types.
- **Relationships:** link/unlink monthly outcomes to yearly goals in the same year; link tasks directly to either goal type.
- **Tasks:** create, list, edit, delete, move dates, add/change/remove times, complete/reopen.
- **Deletion:** the Go backend clears links when a goal is deleted; child goals and tasks remain.
- **History:** select past years/months; daily and weekly views filter the loaded API data.
- **Calendars:** task dates/time fields drive daily/weekly calendars; overlapping events use separate lanes.
- **Refresh:** the header refresh action reloads from Go, including changes made outside Flutter.

The implementation follows the actual Go contract:

- Tasks require an `on` date. A weekly queue entry is a dated, incomplete task without a time block in the selected week. Undated tasks are not sent to Go.
- `weekStart` is the Monday of the task date. Flutter calculates it rather than asking for contradictory input.
- Titles support 1–300 Unicode code points.
- Start/end times are optional together and accept `HH:mm` or `HH:mm:ss`. Seconds are preserved when editing/completing.
- Overlapping time blocks are allowed by Go and by Flutter.
- PUT sends all editable fields, including completion, so toggling a task never erases descriptions or links.
- Numeric uint64 Snowflake IDs are preserved as decimal strings internally and emitted as exact JSON number tokens. They never pass through a JavaScript double.
- Responses use the actual `is_success` envelope; domain errors are displayed in the editing sheet. Goal deletion accepts HTTP 202.
- A successful write is not retried if its following refresh fails; the UI asks for a refresh, avoiding duplicate creates.

The app starts from the API’s data. No sample records are inserted, and the old HTML/browser-snapshot data is not automatically imported. Test fixtures are kept under `test/support`.

## Markdown descriptions

Yearly goals, monthly goals, and tasks have an optional CommonMark `description`.
Tasks use Markdown descriptions for additional details. Create/edit sheets and
detail pages share the description editor. Open a task's title for its detail page;
the edit icon still opens its full editing sheet.

- **Source** edits the exact Markdown string. **Live Preview** is editable,
  revealing syntax near the caret. **Reading** renders non-editable CommonMark.
- Modes retain the same document, selection, and in-memory undo/redo history;
  changing modes does not parse content back into a new document.
- The toolbar has headings, emphasis, lists, quotes, links, code, and rules.
  Ctrl/Cmd+B, I, K, and E apply bold, italic, links, and inline code;
  Ctrl/Cmd+Alt+1 inserts a heading; Ctrl/Cmd+Z and Shift+Z undo/redo.
- Direction follows the first strong letter, with automatic/LTR/RTL overrides.
  Editing surfaces and reading styles use the ambient theme's colors.
- The counter measures `utf8.encode(value).length`, with a 65,535-byte limit.
  Oversized or invalid drafts remain editable. Failed saves retain the draft.
- **Remove description** sends JSON null. Deleting the text leaves a valid empty
  string; **Add description** also allows storing an explicitly empty string.
- CommonMark parsing validates raw HTML and unsafe link/image destinations without
  rejecting unmatched formatting or HTML examples inside code. Rendering uses
  Flutter widgets, with raw HTML uninterpreted and URL checks at navigation and
  image-loading boundaries. The backend remains the validation authority.
- Full-resource PUTs include the description; completion changes preserve it.
  Detail-page description saves retain the latest other editable fields.

The editor dependency is pinned to [LiveMD 0.6.0](https://pub.dev/packages/livemd_flutter/versions/0.6.0).
Its package source was reviewed before installation: its controller stores the
original Markdown and source offsets, with no HTML/AST serialization round trip.
It supports web and requires Dart 3.13.1+/Flutter 3.35+, compatible with the local
Flutter 3.47.9/Dart 3.13.7 SDK. Unsupported Live Preview syntax remains literal
source; Reading uses `flutter_markdown_plus` configured for CommonMark. Rendering
can therefore differ for unsupported constructs while the stored source remains
unchanged. Mixed-direction caret/layout behavior still needs browser verification.
Drafts and undo history are in memory for the lifetime of the open editor, not
persistent across navigation or a browser refresh.

Run on `http://localhost:8080` (or `http://127.0.0.1:8080`) for local backend CORS.

## Backend changes required for the web client

The Go checkout’s documentation advertised reads, but only its POST/PUT/DELETE handlers were registered. This implementation adds GET list/detail routes using its existing repository methods:

- `GET /api/v1/goals` and `GET /api/v1/goals/{id}`
- `GET /api/v1/tasks` and `GET /api/v1/tasks/{id}`

Read filters follow repository capabilities: goal `type`, `year`, `month`, `parentId`, repeated `id`; task `goalId`, `goalTree`, `completed`, `on`, `weekStart`. Input validation, the authenticated account identity, and existing error envelopes are preserved. The server also gets loopback-only CORS for the web app. Calendar and scheduling use the existing goal/task endpoints.

Backend files changed: `internal/delivery/http/{handler.go,read.go,read_test.go}`, `internal/delivery/http/middleware/{cors.go,cors_test.go}`, `internal/server.go`, `app/crud_test.go`, and `docs/API.md`.

## Code organization

```text
lib/
  models/       Immutable goals, tasks, planner times, and planner snapshot
  domain/       Storage-independent planning validation and domain errors
  data/         Typed HTTP API, lossless ID codec, operation-based repository
  controllers/  Riverpod planning/navigation controllers, serialized API writes
  views/
    screens/    Today, Week, Goals, Goal Detail
    forms/      Task and goal editing sheets
    widgets/    Calendar lanes, task rows, goal cards, navigation and feedback
  core/         Theme, date math, calendar placement, browser routes
```

There is no snapshot overwrite endpoint. Each user action calls the corresponding POST/PUT/DELETE operation; successful writes reload the server-owned data. The repository and clock are injectable for tests. Forms own only temporary editing state and share action/error widgets. Domain validation owns task and goal rules; controllers coordinate serialized writes and reloads. A shared planner time value parses and formats second-precision times in forms and API mapping. Browser hash routes support static hosting without rewrite rules.

## Check and build

```sh
./scripts/check
```

This runs static analysis, deterministic tests, and the release web build. Run the live Go/PostgreSQL test while the API is running:

```sh
./scripts/flutter test test/integration/live_api_test.dart --dart-define=LIVE_API_TEST=true
```

Verify registration, login, 24-hour tokens, authenticated task access, logout, and account deletion against the running backend:

```sh
./scripts/flutter test test/integration/live_auth_test.dart --dart-define=LIVE_API_TEST=true
```

This authentication test creates a temporary account and removes it and its task afterward. The backend's `AccessLifetime` defaults to 24 hours; a zero value produces immediately expired tokens.

The live test creates uniquely named records, exercises the flows, and deletes only its own records afterward. It is skipped in the default test run. Go’s own database integration tests use isolated schemas via `ATM_TEST_POSTGRES`; never point that variable at production.

Production output is in `build/web`. `./scripts/serve` serves that build on port 8080 while the Go API runs on 5100. The release includes fonts and CanvasKit locally. Configure another API at build/run time with:

```sh
./scripts/flutter build web --no-web-resources-cdn --dart-define=API_BASE_URL=https://your-api.example/api/v1
```

A hosted API must allow the hosted app’s origin and have real authentication before public use.

## Flutter installation

Flutter **3.47.9** / Dart **3.13.7** is installed at `~/development/flutter`. The `scripts/flutter` wrapper uses Flutter-documented CFUG artifact/package mirrors because Google’s artifact host returned HTTP 403 on this machine. Override `FLUTTER_ROOT`, `FLUTTER_STORAGE_BASE_URL`, and `PUB_HOSTED_URL` as needed.

Only the web app target is generated/enabled. Android SDK, Android Studio, Xcode, CocoaPods, emulators, and simulators were not installed. Flutter may download small universal helper caches during CLI commands even with mobile targets disabled.

The [Flutter Expert skill](https://github.com/Jeffallan/claude-skills/tree/main/skills/flutter-expert) is installed at `~/.codex/skills/flutter-expert` and guides the project’s widgets, state management, routing, and tests. The original HTML design references remain in `prototype.html` and `design.html`.
