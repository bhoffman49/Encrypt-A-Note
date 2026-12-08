# ENCRYPT-A-NOTE — project brief

A rebuild of **Crypt-o-Text 1.24** (Savard Software, 1997, Delphi 32-bit) with the
same look and behaviour, but modern, passphrase-based cryptography.

## Origin

Encrypt-A-Note was modelled on **Crypt-o-Text 1.24** (Savard Software, 1997)
during development: its original EXE, help file and screenshots were studied as a
behaviour reference. None of that program's code or resources are included here,
and the original is not redistributed — this release is fresh code only. The
reverse-engineering material used during development stays in the private working
tree.

Known message envelope of the original (design reference only, not compatibility):

```
********************** START  Crypt-o-Text **********************
CoT/0124/03/8/86
<base64 body, wrapped>
CoT/41906
********************** END  Crypt-o-Text **********************
```

## Decisions already made

- **Name: ENCRYPT-A-NOTE.** One constant (`Ean.Envelope.EanName`); both banners
  are generated from it, never typed twice.
- **Passphrase-only.** No recipient keys, no key management. A phrase is
  required, **unless** "Scramble without a phrase" is ticked: that mode encrypts
  with a fixed public key, so anyone holding the program can read the note. It
  is the original's "password-protect (if desired)" behaviour, kept as an
  explicit choice (`docs/BEHAVIOUR.md` B42a, `docs/CRYPTO.md` §2a).
- **No compatibility with old Crypt-o-Text messages.** The old cipher does not
  need to be reversed.
- **Personal use, possibly released as freeware/open source.** Fresh code, new
  icons, distinct name. No registration scheme.
- **KDF: PBKDF2-HMAC-SHA256, 600 000 iterations**, via Windows CNG. Decided
  against Argon2id for v1: it would mean ~1 500 lines of unaudited crypto in
  Delphi, and no third-party DLL is allowed. `docs/CRYPTO.md` §1 has the
  reasoning; the envelope names its KDF so v2 can add Argon2id.
- **Cipher: a choice of three**, all authenticated, selected from a drop-down in
  the toolbar: AES-256-GCM (default), AES-256-CBC + HMAC-SHA256, and
  ChaCha20-Poly1305 when the OS provides it. The note header names the cipher,
  so decryption is automatic. The header line is the AAD, so neither the cipher
  nor the KDF parameters can be downgraded without breaking authentication.

## The registration joke

About has a `Register...` button that takes a name and an `NB-XXXXXXXX-XXXX`
key. Nothing unlocks: a valid key stores the name in the INI and the About box
shows `<name>  Registered` in green. The scheme is the owner's AI PROJECT scheme
(`ActivationKey.pas`), ported into `src\Ean.Registration.pas` and checked
value-for-value against that unit, so the existing KeyMaker.exe matches.

## Message format (v1)

Protected note (format version 2):

```
********************** START  ENCRYPT-A-NOTE *************************
EAN/2/aes-256-gcm/pbkdf2-sha256/600000/256
salt=<base64> nonce=<base64>
<base64 ciphertext||tag, 64 columns>
**********************  END   ENCRYPT-A-NOTE *************************
```

Scrambled note (no phrase; opens for anyone holding the program):

```
EAN/2/aes-256-gcm/none/0/0
```

The cipher field carries `aes-256-gcm`, `aes-256-cbc-hmac` or
`chacha20-poly1305`. Version 1 notes (no cipher field) still open and are part
of the test suite; `docs\sample-note-v1.txt` is the fixture.

Banners are 70 columns, computed from the name. Body is base64 of
ciphertext+tag. `docs/CRYPTO.md` is normative for grammar, parsing leniency and
key handling.

## Where things are

| Path | What |
|---|---|
| `docs/BEHAVIOUR.md` | Numbered behaviour spec (B1–B84) and the deliberate deviations (D1–D8). |
| `docs/CRYPTO.md` | KDF decision, envelope grammar, parsing rules, acceptance tests. |
| `src/` | The Delphi 12 program: forms, `Ean.Suites` (cipher menu), `Ean.Crypto`, `Ean.Envelope`, `Ean.Base64`, `Ean.BCrypt`, `Ean.Settings`, `Ean.AppInfo`. |
| `tools/` | `EanTest` (engine tests), `UiSmoke` (form state tests), `EanOpen` (decrypt from the command line), `UiShot` (renders forms to PNG), `check_encoding.ps1` (build-time BOM guard), `make_icon_res.py` (builds `appicon.res`). |
| `build.bat` | brcc32 + dcc32 for the app and both tools. |
| `run-encryptanote.bat` | Launcher that handles the integrity-label dance (see below). |

## Build and run

```
build.bat                  compile app + tools (debug)
build.bat release          same, with -$D- -$L- -$O+ (no debug info, optimised)
tools\EanTest.exe          engine and envelope checks (currently all pass)
run-encryptanote.bat       launch the GUI
```

Build with `dcc32` from RAD Studio 23.0 (`C:\Program Files (x86)\Embarcadero\Studio\23.0\bin`),
as in the Folder Clone project. No `.dproj`, no IDE required.

### Integrity label — superseded advice

The older note here said to raise `G:\Deepseek` to Medium once per session.
**Do not.** The Low label is what lets the sandboxed build process write to the
workspace; raising it breaks every later build. The working pattern (from Folder
Clone) is to leave the workspace Low and let `run-encryptanote.bat` raise only
the EXE to Medium, start it, then set it back to Low so the next build can
overwrite the file.

## Next steps

1. **UI command tests.** The engine is covered by `EanTest` and the form state by
   `UiSmoke`; the modal commands (encrypt/decrypt wiring) are still hand-checked.
2. **DPI measurement.** Icons, status panels and the window floor now scale with
   `Screen.PixelsPerInch`, but this machine runs at 96 DPI — 125 %/150 % is
   reasoned-about, not measured. `EAN_ICON_PIXELS=24` forces the 2x icon path.
3. **`COT.HLP` decode.** Optional, and uses the original help file from the
   private working tree (not shipped here): its topic text is phrase-compressed
   WinHelp 3.x; decoding it would confirm wording for dialogs that were inferred.
4. **IDE build** into a folder outside `G:\Deepseek` for a launchable copy with a
   normal integrity label (see `STATUS.md`).

