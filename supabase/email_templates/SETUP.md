# Email verification & branded emails — Supabase setup

The app-side work is done (deep link, sign-in landing, branded templates in this
folder). These are the dashboard steps that only you can do, because they live
in your Supabase project, not in the code.

Do them in this order.

---

## 1. Turn on email confirmation

**Authentication → Providers → Email**

- **Confirm email**: ON

With this on, a new sign-up must click the link in their email before they can
sign in. That is the whole flow below.

---

## 2. Let the app's deep link be a valid redirect

**Authentication → URL Configuration**

- **Redirect URLs** → *Add URL* →
  ```
  afriq://verify-callback
  ```
- **Site URL**: leave your existing value, or set it to `afriq://verify-callback`
  too. (Site URL is only the fallback; the Redirect URL above is what matters.)

This must match `AfriqConfig.emailRedirectUrl` in the app **exactly**. If it is
missing, Supabase refuses the redirect and the link dead-ends in the browser.

> How it works: the user taps **Confirm my email** → the browser hits Supabase,
> which marks the address verified → Supabase redirects to `afriq://verify-callback`
> → Android reopens AFRIQ on the **sign-in screen** with an "email confirmed"
> banner. The app deliberately does **not** auto-sign-in; the address is already
> verified server-side, so they just log in with their password. This also works
> if they open the email on a laptop: verification still happens, and they sign
> in on the phone.

---

## 3. Install the branded email templates

**Authentication → Emails** (a.k.a. *Email Templates*)

For each template below, switch the editor to **HTML/source** and paste the file
from this folder, replacing what is there. Do **not** change the `{{ .ConfirmationURL }}`
placeholder — Supabase fills it in.

| Supabase template | Paste this file |
|---|---|
| **Confirm signup** | [`confirm_signup.html`](confirm_signup.html) |
| **Reset password** | [`reset_password.html`](reset_password.html) |

Suggested **subjects** (set in the same screen):

- Confirm signup → `Confirm your AFRIQ email`
- Reset password → `Reset your AFRIQ password`

This removes the generic Supabase wording. The **sender address** is handled next.

---

## 4. Send from your own address (remove the supabase.io sender)

Until you do this, emails come from a `…@supabase.io`-style address and Supabase
throttles them to a few per hour — too few for a real tester group. Connect a
free email service with custom SMTP.

### 4a. Create a sending account (Resend — free 3,000/month)

1. Sign up at **resend.com**.
2. **Domains → Add Domain**. Ideally a domain you own (e.g. `afriq.app`); add the
   DNS records Resend shows (SPF/DKIM) at your registrar and wait for *Verified*.
   - No domain yet? You can test with Resend's shared `onboarding@resend.dev`,
     but it only delivers to **your own** address — fine for a first test, not for
     other testers. A cheap domain is worth it before wider testing.
3. **API Keys → Create API Key**. Copy it (starts with `re_…`).

### 4b. Point Supabase at it

**Project Settings → Authentication → SMTP Settings** → *Enable Custom SMTP*:

| Field | Value |
|---|---|
| Sender email | `no-reply@yourdomain` (e.g. `no-reply@afriq.app`) |
| Sender name | `AFRIQ` |
| Host | `smtp.resend.com` |
| Port | `465` |
| Username | `resend` |
| Password | your `re_…` API key |

Save, then use **Send test email** to confirm it arrives from your address.

> Any provider works (Brevo, SendGrid, Mailgun, Amazon SES). Resend is just the
> quickest free option. The only Supabase-specific part is the SMTP fields above.

---

## Checklist

- [ ] Confirm email is ON
- [ ] `afriq://verify-callback` is in Redirect URLs
- [ ] Both templates pasted, subjects set
- [ ] Custom SMTP enabled and test email received from your address
- [ ] Install the new APK, create a test account, tap the email link → AFRIQ
      reopens on the sign-in screen with the green "email confirmed" banner
