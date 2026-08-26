# AFRIQ — Google Play submission checklist

Everything needed to get AFRIQ approved on Google Play. Items marked **[you]**
are done in the Play Console or on your machine; **[done]** is already handled in
the app/code.

---

## 1. Signing & build [you]

- [done] Release signing reads from a gitignored `android/key.properties`; falls
  back to the debug key locally so `flutter run --release` still works.
- **[you]** Generate an upload keystore and create `android/key.properties` from
  [`key.properties.example`](../android/key.properties.example).
- **[you]** In Play Console, enrol in **Play App Signing** (recommended): you
  upload with your upload key; Google manages the final app‑signing key.
- Build the upload artifact (an **App Bundle**, not an APK — Play requires .aab):
  ```bash
  flutter build appbundle --release
  ```
  Output: `build/app/outputs/bundle/release/app-release.aab`.

## 2. Versioning [you, each release]

- Version comes from `pubspec.yaml` (`version: 1.0.0+1` → versionName 1.0.0,
  versionCode 1). Bump the `+N` build number every upload — Play rejects a
  duplicate versionCode.

## 3. Target API level [done]

- compileSdk / targetSdk = 36, minSdk = 24. Meets Play's current target‑API
  requirement. No action unless Play raises the bar before you ship.

## 4. Privacy policy [you]

- **[you]** Host [`docs/privacy_policy.md`](privacy_policy.md) at a public URL
  and paste that URL in Play Console → App content → Privacy policy. (In‑app
  policy screen is already in Settings.)

## 5. Data Safety form [you]

Play Console → App content → Data safety. Answers for AFRIQ:

| Question | Answer |
|---|---|
| Does the app collect or share user data? | **Yes** |
| **Data types collected** | Email address; Name; App activity (your study content, quiz results, progress); User IDs (account id) |
| Is data **shared** with third parties? | Yes — processed by Supabase (backend) and Google Gemini (generates study material from the source text you choose). Not sold, not used for ads. |
| Is data **encrypted in transit**? | **Yes** (HTTPS) |
| Can users **request deletion**? | **Yes** — in‑app (Settings → Delete account) and by contacting support |
| Is collected data **required or optional**? | Account data required to sign in; study content is user‑provided |

Purposes: **App functionality** and **Account management** only (no analytics
SDK, no advertising).

## 6. Content rating [you]

- Play Console → App content → Content rating questionnaire. AFRIQ is an
  education app: no violence, no sexual content, no gambling. Expected rating:
  **Everyone / PEGI 3**.

## 7. Target audience & children [you] — important

- The app is used by exam candidates, **some of whom are minors**. In Play
  Console → App content → **Target audience and content**, declare the age
  groups honestly (it will likely include under‑18).
- If you include under‑13 (or the local equivalent), Google's **Families**
  policy applies (stricter data rules, no personalised ads — AFRIQ already
  serves no ads). Simplest path: target **13+** if that fits your users.
- The privacy policy already has a children's section; keep it consistent with
  what you declare here.

## 8. Permissions [done]

Declared and all justified — no sensitive/background permissions to explain:
- `INTERNET` — sign‑in, sync, fetching a link/paper
- `POST_NOTIFICATIONS` — study reminders (Android 13+)
- `RECEIVE_BOOT_COMPLETED` — re‑arm reminders after reboot
- Cleartext is allowed (network security config) so http‑only Cameroonian
  school/gov sites load — note this in review notes if asked.

## 9. Store listing [you]

- App name, short + full description (English **and French** recommended, since
  the app is bilingual).
- Screenshots (phone; 2–8), feature graphic (1024×500), app icon (512×512).
- Category: **Education**. Contact email: atangahein@gmail.com.

## 10. Pre‑launch [you]

- Use Play Console's **internal testing** track first (fast, no review wait) to
  put the .aab in front of your testers, then promote to production.
- The **Pre‑launch report** (Play runs the app on real devices) will surface
  crashes/ANRs — check it before going live.

---

### Not blocking approval, but do before public launch
- Custom email sender (Resend) so confirmation mail isn't from a supabase.io
  address and isn't throttled — see [`email_templates/SETUP.md`](../supabase/email_templates/SETUP.md).
- Crash reporting (e.g. Sentry) to see real‑world crashes after launch.
- Run `supabase/009_account_deletion.sql` on the live project so Delete account
  works (Play checks that deletion actually functions).
