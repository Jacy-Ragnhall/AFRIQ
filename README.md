# AFRIQ

A study app for Cameroonian students preparing for the **GCE** (Ordinary and Advanced Level)
and **entrance examinations** (concours: ENS, ENAM, Polytechnique/ENSP, FMSB, ENSET, IRIC,
police and military).

Students add their own material â€” notes, past papers, links â€” and AFRIQ turns it into
flashcards, quizzes and audio overviews. A separate bank of past questions and answers is
curated by admins.

---

## Current state

Slice 1 â€” **Foundation + Sources** â€” is built.

| Area | Status |
| --- | --- |
| Project scaffold, theme, navigation | Done |
| Local database (Drift/SQLite) | Done |
| Notebooks: create, rename, delete, archive | Done |
| Sources: files, links, pasted text | Done |
| Text extraction: PDF, DOCX, TXT, MD, HTML, CSV | Done |
| Flashcards + spaced repetition | Done |
| AI seam (Gemini + offline fallback) | Done |
| Quizzes (MCQ) with scoring and review | Done |
| Audio overviews (AI script + device voice) | Done |
| Past questions bank (Supabase, cached offline) | Done |
| Authentication (email/password) + roles | Done |
| Google / SMS sign-in | Scaffolded, needs external setup |
| Admin publishing tools | Next |

`flutter analyze` is clean and all tests pass.

---

## Architecture

The app is **offline-first** by requirement, not by convenience: the students it targets have
expensive, intermittent mobile data and low-end Android devices. Everything a student adds
lives on their device, and no feature blocks on a network call.

```
lib/
  core/theme/        Brand palette and Material 3 theme
  domain/
    models/          Plain Dart. No Drift, no Supabase, no Flutter.
    repositories/    Interfaces only â€” the seam the app codes against.
  data/
    local/           Drift schema, mappers, on-device file paths
    repositories/    Drift implementations of the domain interfaces
    services/        Text extraction, source ingestion
  app/               Providers, router, shell
  features/          Screens, grouped by feature
```

The rule that matters: **nothing above `data/` knows how storage works.** Screens depend on
`NotebookRepository`, never on `AppDatabase`. When Supabase is added it becomes a second
implementation behind the same interface, wired up in `app/providers.dart`, and no screen
changes.

Three deliberate choices worth knowing:

- **Row classes are named `*Row`.** `NotebookRow` is the Drift row; `Notebook` is the domain
  model. They are not the same type and the mapping between them is explicit, in
  `data/local/mappers.dart`.
- **File paths are stored relative**, never absolute. iOS rewrites the app container path on
  every reinstall and OS upgrade, so an absolute path would dangle.
- **Extracted text lives in its own table.** Listing a notebook must never pull megabytes of
  document text into memory.

## Text extraction

| Format | How |
| --- | --- |
| PDF | `syncfusion_flutter_pdf`, all pages |
| DOCX | unzip, read `word/document.xml`, preserve paragraph breaks |
| TXT / MD / CSV | UTF-8, falling back to Latin-1 for material that is not valid UTF-8 |
| HTML / links | `package:html`, junk elements stripped, block elements read individually |

PDF and DOCX parsing run on a **background isolate** â€” both are synchronous and CPU-bound, and
doing them on the UI thread visibly freezes a low-end phone.

Scanned PDFs with no text layer are detected and reported plainly rather than silently
producing an empty source. This is common for photocopied past papers; OCR is not implemented.

---

## Study features

**Flashcards** use SM-2 spaced repetition â€” the algorithm behind Anki. Cards a student recalls
easily come back exponentially less often (1 day, 6, 15, 38, 95â€¦), cards they forget reset to
the start. This is what makes a deck sustainable across a GCE year instead of an ever-growing
pile. Cards forgotten four times are flagged as leeches, which usually means the card is badly
written rather than the material being hard.

**Quizzes** are multiple choice by default, because that is the format the concours actually
use. Answering shows whether it was right *and why*, and the results screen leads with the
questions that were missed rather than the score. Per-question history is kept, so weak spots
can be surfaced later.

**Audio overviews** store a *script*, not an audio file. The AI writes a spoken explainer and
the phone's own text-to-speech reads it aloud. That makes overviews free to generate, instant
to replay, and fully usable with no connection â€” which matters far more to these students than
a natural-sounding voice does. The script stays on screen and is tappable, so a student can
follow along, jump to any part, or just read it if their phone has no speech voice installed.

The trade-off is honest: the voice is the phone's, so it sounds robotic rather than like a
podcast. Swapping in cloud voices later means implementing `TtsService` again and changing one
provider â€” the player, storage and UI do not move.

## The past-questions bank

Papers are published centrally in **Supabase** and are read-only to students. Row-level security
is the boundary, not the client: published papers are readable by signed-out users on purpose, so
the bank works before authentication exists, while drafts stay invisible until an admin publishes
them.

Every fetch writes through to a local cache. A student who loses connection keeps the papers they
have already opened, with a banner saying the list may be out of date; a student who has never
been online gets an explanation rather than an empty list pretending the bank is empty.

Two things worth knowing if you touch this:

- **The RLS helper functions live in a `private` schema.** Anything in `public` is exposed by
  PostgREST as a callable `/rest/v1/rpc/` endpoint, which would turn a role check into a
  role-lookup oracle for anyone on the internet.
- **The publishable key is committed on purpose**, unlike the Gemini key. It grants nothing by
  itself and RLS decides every row it can reach. The key that must never appear in this repo is
  the service-role key, which bypasses RLS entirely.

## Authentication and roles

Sign-in is **required** — there is a login wall — but it does not break the offline-first
design. Supabase persists the session on the device, so after the first sign-in the app opens
and works with no network call; only the very first launch needs a connection, which is
unavoidable for any account model.

The four roles (`super_admin`, `admin`, `student`, `parent`) live in the `profiles` table.
A database trigger creates a profile row automatically for every new account, always as a
**student** — roles are never chosen at sign-up, enforced by the database rather than hidden in
the UI. Promotion to admin is a deliberate act by a super admin.

**Bootstrapping the first super admin:** because `grant_role` self-checks that the caller is
already a super admin, the very first one has to be set by a direct database update from the
service role. Sign up in the app, then run (via the Supabase SQL editor or MCP):

```sql
update public.profiles set role = 'super_admin'
where id = (select id from auth.users where email = 'you@example.com');
```

### Sign-in methods

- **Email / password** — works now, free, no external setup.
- **Google** — fully implemented, off by default because it cannot work without OAuth
  credentials. To switch it on:
  1. In **Google Cloud Console** → *APIs & Services → Credentials*, create two OAuth client IDs:
     an **Android** one (needs the app's package name `com.afriq.app` and your signing SHA-1)
     and a **Web** one.
  2. In **Supabase** → *Authentication → Providers → Google*, enable it and paste the **Web**
     client ID and secret.
  3. Build with both flags:
     `--dart-define=ENABLE_GOOGLE_AUTH=true --dart-define=GOOGLE_SERVER_CLIENT_ID=<web client id>`

  Use the **Web** client ID for `GOOGLE_SERVER_CLIENT_ID`, not the Android one — it is the
  audience both Google and Supabase validate the token against, and using the Android ID fails
  with a confusing mismatch error.
- **Phone / SMS** — scaffolded, off by default. **Costs money per message** and needs an SMS
  provider (e.g. Twilio) connected to Supabase Auth. Enable with
  `--dart-define=ENABLE_PHONE_AUTH=true` once a provider is configured.

Until enabled, the Google and phone buttons appear but explain they are not set up yet rather
than failing with a server error.

## AI generation

Both are generated through `AiService`, which has two implementations:

- **`GeminiAiService`** â€” used when a Gemini API key is present at build time.
- **`FakeAiService`** â€” the offline fallback. It really does build cards, using sentence
  analysis rather than a language model, so the whole flow works with no key, no network and no
  cost. Decks it produces are labelled "offline" in the UI so nobody mistakes their quality for
  AI-written cards.

The choice happens in one place, `aiServiceProvider` in [lib/app/providers.dart](lib/app/providers.dart).

### Supplying a key

Copy the example file and put your key in it. `dart_define.json` is gitignored â€” **never commit
it**.

```bash
cp dart_define.example.json dart_define.json
```

Then run or build with it:

```bash
flutter run --dart-define-from-file=dart_define.json
```

Get a free key at [aistudio.google.com](https://aistudio.google.com).

> **The key ships inside the app binary.** `--dart-define` compiles it into the APK, where a
> determined user can extract it. That is acceptable for development and a private beta, but
> **not for public release** â€” anyone could pull the key and spend against your quota. The fix is
> the planned Supabase backend: the app calls your server, the server holds the key. Only
> `GeminiAiService` changes when that happens.

## Running it

Requires Flutter 3.44+ and the Android toolchain.

```bash
flutter pub get
```

Drift generates code. After changing anything in `lib/data/local/database.dart`:

```bash
dart run build_runner build
```

Run on a connected device or emulator:

```bash
flutter run
```

Checks:

```bash
flutter analyze
```

```bash
flutter test
```

### Notes on this machine

- The project must **not** live in a OneDrive-synced folder â€” sync corrupts build artefacts.
- iOS code is written to be compatible, but **building an IPA requires a Mac**.

---

## What is deliberately not here yet

**Authentication.** The four roles (super admin, admin, student, parent) exist as
`UserRole` in the domain layer and are used for permission checks, but nothing authenticates
yet â€” the app runs as a student on their own device. Sign-in is the last slice on purpose, so
that every feature before it is usable without an account.

**A server.** There is none. Generated audio and extracted text are device-only. Supabase is
the chosen backend and the code is shaped for it, but it is not wired up.

**Quizzes and audio overviews.** Both reuse the `AiService` seam that flashcards established,
so they are smaller pieces of work than the first AI feature was. Audio additionally needs a
decision on on-device TTS (free, offline, robotic) versus cloud TTS (better, costs money, needs
network).

**Verifying Gemini end to end.** The request and response handling is covered by tests against
recorded payloads, including the older API envelope and every failure mode, but it has not yet
run against the live service with a real key.
