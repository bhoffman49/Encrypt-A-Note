# Encrypt-A-Note

A small Windows note encryptor, modelled on Crypt-o-Text 1.24 (1997) but built
on modern cryptography. Type a note, choose a phrase, and you get a block of
plain ASCII to paste into e-mail or chat. The other side pastes it back in and
types the same phrase.

**No keys, no accounts, no registration. If the phrase is lost, the note is
lost.**

## Screenshots

| Main window | Passphrase | About |
|---|---|---|
| ![Main window](docs/screenshots/main-window.png) | ![Passphrase dialog](docs/screenshots/passphrase-dialog.png) | ![About box](docs/screenshots/about.png) |

## What it does

- Three ciphers, chosen from a drop-down in the toolbar:
  **AES-256-GCM** (default), **AES-256-CBC + HMAC-SHA256**, and
  **ChaCha20-Poly1305** when Windows provides it. All are authenticated: a wrong
  phrase or a tampered note fails cleanly instead of producing garbage.
- The note records which cipher and KDF it used, so decryption is automatic —
  you never have to remember how a note was made.
- Key from PBKDF2-HMAC-SHA256, 600 000 iterations, 16-byte random salt, random
  nonce per note.
- **Scramble mode**: tick "Scramble without a phrase" and the note opens for
  anyone who has the program — for two people who cannot exchange a secret.
  It hides text from whoever intercepts it; it is not secret from a reader who
  knows the format, and the dialog says so.
- Everything through Windows CNG (`bcrypt.dll`). No third-party code, no DLLs
  to ship.
- The note names its own format, KDF and parameters, so old notes stay readable
  when defaults change, and a newer note says so instead of guessing.
- AES-256 keeps roughly 128-bit strength against Grover's algorithm. There is
  no key exchange, so there is no post-quantum key exchange to worry about —
  and no such claim is made.

## Envelope

```
********************** START  ENCRYPT-A-NOTE *************************
EAN/2/aes-256-gcm/pbkdf2-sha256/600000/256
salt=<base64> nonce=<base64>
<base64 ciphertext||tag, wrapped at 64 columns>
**********************  END   ENCRYPT-A-NOTE *************************
```

`docs/CRYPTO.md` is the normative description.

## Build

Needs Delphi 12 (RAD Studio 23.0) on the PATH or at the default install
location:

```
build.bat
```

Produces `src\EncryptANote.exe`, `tools\EanTest.exe` (engine tests) and
`tools\UiShot.exe` (renders the forms to PNG for review).

## Run

Double-click `run-encryptanote.bat`. It starts the EXE at the integrity level
Windows will accept; see `STATUS.md` for why that matters.

## Layout

| Path | Contents |
|---|---|
| `src/` | Program, forms, crypto, envelope, settings |
| `docs/` | Behaviour spec, crypto and format |
| `tools/` | Engine tests, form renderer, build-time encoding check |

`PROJECT.md` is the brief and the resume point.

## Licence

MIT — see `LICENSE`.

Encrypt-A-Note is fresh code with its own name and icons. It was modelled on the
look and behaviour of Crypt-o-Text 1.24 (Savard Software, 1997), but contains
none of that program's code or resources, and the original is not distributed
with it.

