# AFRIQ

Offline-first study app for Cameroonian students preparing for the **GCE**
(Ordinary and Advanced Level) and **entrance examinations** (concours: ENS,
ENAM, Polytechnique/ENSP, FMSB, ENSET, IRIC, police and military).

Students add their own material — notes, past papers, links — and AFRIQ turns
it into flashcards, quizzes, audio overviews, and a grounded tutor. A separate
bank of past questions is curated by admins and cached on device.

English and French. Built with Flutter for Android (iOS-compatible, Mac
required to ship an IPA).

---

## What it does

| For students | For parents | For admins |
| --- | --- | --- |
| Notebooks of files, links, and pasted text | Linked view of a child's progress | Publish past papers and mark schemes |
| Flashcards with SM-2 spaced repetition | | Manage exam types |
| MCQ quizzes with explanations and weak-spot review | | Promote / manage users (super admin) |
| Audio overviews (script + on-device TTS) | | |
| Tutor answers from *your* sources only | | |
| Timed mocks and PDF past papers | | |
| Streaks, reminders, exam countdown | | |

Study content lives on the phone. The app is designed for expensive,
intermittent mobile data and low-end Android devices: no student feature
blocks on a network call after the first sign-in.

---

## Stack

- **Flutter** + **Riverpod** + **go_router**
- **Drift / SQLite** for on-device data
- **Supabase** for auth, roles, the past-paper bank, and optional progress sync
- **Google Gemini** for generation, with a real offline fallback when no key
  is configured

```
lib/
  core/              Theme and build-time config
  domain/            Models and repository interfaces (no Drift, no Flutter)
  data/              Drift, Supabase, extraction, AI implementations
  app/               Providers, router, shell
  features/          Screens, grouped by feature
```

Screens depend on domain interfaces, never on `AppDatabase` or the Supabase
client. Storage can change behind `app/providers.dart` without touching UI.

Three rules that matter if you touch the code:

- **Row classes are named `*Row`.** `NotebookRow` is Drift; `Notebook` is the
  domain model. Mapping is explicit in `data/local/mappers.dart`.
- **File paths are stored relative**, never absolute. iOS rewrites the app
  container path on reinstall.
- **Extracted text lives in its own table.** Listing a notebook must never
  pull megabytes of document text into memory.

---

## Running it

Requires Flutter 3.24+ (SDK `^3.12.2` in `pubspec.yaml`) and the Android
toolchain.

```bash
flutter pub get
flutter run
```

After changing `lib/data/local/database.dart`:

```bash
dart run build_runner build
```

Checks:

```bash
flutter analyze
flutter test
```

### Gemini (optional)

Copy the example file, put your own key in it, and **never commit**
`dart_define.json`.

```bash
cp dart_define.example.json dart_define.json
flutter run --dart-define-from-file=dart_define.json
```

Get a free key at [Google AI Studio](https://aistudio.google.com).

Without a key the app still generates cards and quizzes via `FakeAiService`
(sentence analysis, labelled “offline” in the UI). The tutor needs a real
model and is hidden when none is configured.

`--dart-define` compiles the key into the APK. That is fine for development
and a private beta, not for a public store listing. For production the key
should live on a server; only `GeminiAiService` would need to change.

### Notes on this machine

- Keep the project **out of OneDrive** — sync corrupts Flutter build artefacts.
- iOS code is written to be compatible; **building an IPA requires a Mac**.

---

## Authentication and roles

Sign-in is required when Supabase is configured. The session is persisted on
device, so after the first login the app opens offline.

Roles live in `profiles` and are created by a database trigger. Every new
account is a **student**. Roles are never chosen at sign-up.

| Role | Can |
| --- | --- |
| `student` | Own notebooks and generated material |
| `parent` | Read-only view of a linked child's progress |
| `admin` | Curate the past-questions bank |
| `super_admin` | Admins plus user/role management |

**First super admin** — `grant_role` requires an existing super admin, so the
first one is set from the service role (SQL editor):

```sql
update public.profiles set role = 'super_admin'
where id = (select id from auth.users where email = 'you@example.com');
```

### Sign-in methods

- **Email / password** — works now.
- **Google** — implemented, off by default. Enable after OAuth is set up:
  1. Google Cloud Console → credentials: an **Android** client
     (`com.afriq.app` + signing SHA-1) and a **Web** client.
  2. Supabase → Authentication → Google: paste the **Web** client ID and secret.
  3. Build with
     `--dart-define=ENABLE_GOOGLE_AUTH=true --dart-define=GOOGLE_SERVER_CLIENT_ID=<web client id>`

  Use the **Web** client ID for `GOOGLE_SERVER_CLIENT_ID`, not the Android one.
- **Phone / SMS** — scaffolded, off by default. Needs a paid SMS provider
  (e.g. Twilio) on Supabase Auth.
  `--dart-define=ENABLE_PHONE_AUTH=true`

Until enabled, the Google and phone buttons explain they are not set up
rather than failing against the server.

---

## Past-questions bank

Papers are published in Supabase and are read-only to students. Published
papers are readable while signed out (by design); drafts stay invisible until
an admin publishes them.

Every fetch writes through to a local cache. Offline students keep papers they
have already opened, with a banner that the list may be stale.

- RLS helper functions live in a **`private` schema**. Anything in `public` is
  exposed by PostgREST as `/rest/v1/rpc/`.
- The **publishable** key is committed on purpose. It grants nothing by itself;
  RLS decides every row. Never commit the **service-role** key.

SQL lives under [`supabase/`](supabase/).

---

## Study features

**Flashcards** use SM-2 (Anki’s algorithm). Easy cards stretch out (1, 6, 15,
38, 95… days); forgotten cards reset. Cards failed four times are flagged as
leeches — usually a badly written card, not hard material.

**Quizzes** are multiple choice, matching the concours format. The result
screen leads with misses, not the score. Per-question history feeds weak-spot
review.

**Audio overviews** store a *script*, not a sound file. Gemini (or the offline
generator) writes an explainer; the phone’s TTS reads it. Instant replay, no
download, works with no connection. The script stays on screen and is tappable.

**Tutor** answers only from the notebook’s extracted text, so it stays on
syllabus. Offered only when Gemini is configured.

**Text extraction**

| Format | How |
| --- | --- |
| PDF | `syncfusion_flutter_pdf`, all pages, background isolate |
| DOCX | unzip `word/document.xml`, paragraph breaks kept, isolate |
| TXT / MD / CSV | UTF-8, then Latin-1 |
| HTML / links | `package:html`, junk stripped |

Scanned PDFs with no text layer are reported plainly. OCR is not implemented.

---

## Store / privacy

- Privacy policy: [`docs/privacy_policy.md`](docs/privacy_policy.md)
- Play listing checklist: [`docs/play_store_checklist.md`](docs/play_store_checklist.md)

Package id: `com.afriq.app`.
