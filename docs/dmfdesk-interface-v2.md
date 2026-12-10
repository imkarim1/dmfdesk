# DMFDesk interface v2 - build plan

Scope: Level 2 interface work agreed on 2026-12-10. Fork-only changes on top of
stock RustDesk. No protocol changes, no new release assets.

## Screens

Single centered column, Arabic RTL, numbers kept LTR.

- Home: two tabs (الرئيسية / السجل), two-mode switch on top (محتاج مساعدة /
  بساعد حد), device card with ID and one-time password (copy, refresh), connect
  card with one input and one primary button.
- Consent: incoming request dialog with the requesting device ID, موافق / رفض,
  and a note that the session can be ended at any time.
- Session: top bar with live indicator, connected device, encrypted tag, and a
  red end-session button that is always visible. Fixed-password sessions also
  show an amber pill and an amber strip saying nobody approved on the device.
- History: second tab, local list of past connections.
- Settings: fixed password is opt-in and off by default; strength rules are the
  ones RustDesk already enforces (8+ chars, upper, lower, digit, matching
  confirmation); the one-time password stays on either way.

## Password model

- One-time password: always available, rotates by itself, always needs the
  consent tap.
- Fixed password: opt-in, connects without the tap, shows the amber indicator
  in every session, and can be switched off to return to tap-only.

## Code changes

1. src/server/connection.rs - approval split. Stock RustDesk has a single
   approve-mode gate: 'click' puts the consent prompt in front of every password
   connection, 'password' lets every correct password through. We keep
   approve-mode = password and add: when the password that matched was the
   temporary one, take the consent path that click mode uses.
2. flutter/lib/desktop/pages/desktop_home_page.dart - single-column home
   layout per the mockup.
3. flutter/lib/desktop/pages/desktop_setting_page.dart - fixed-password switch
   mapped onto the existing verification method (one-time only vs both).
4. src/lang/ar.rs, src/lang/en.rs - new strings.

## Tests

Rust unit tests for the approval decision: temporary password requires consent,
permanent password does not, click mode requires consent for both.

## Not in scope

Installer/signing, Defender false-positive work, unattended access beyond the
fixed password, and any change to the nightly release or deploy key.
