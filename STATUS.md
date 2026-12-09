# Encrypt-A-Note — status and resume notes

Version **0.1.1**, built 2026-12-08. This is the first working build: the
engine, the envelope and all four windows exist and the app runs.

**0.1.1 fixes a critical regression in 0.1.0**: the passphrase dialog wiped
its own field as it closed, *before* the encrypt/decrypt code could read it,
so every attempt reported "A phrase is required". The wipe now runs after the
caller reads the phrase. Regression tests added to tools\UiSmoke.dpr.

## What works

- Encrypt: Action | Encrypt (Ctrl+E), phrase + confirmation, envelope replaces
  the text, state changes to "Encrypted Text".
- Cipher drop-down in the toolbar: AES-256-GCM (default), AES-256-CBC +
  HMAC-SHA256, ChaCha20-Poly1305 (listed only when the OS has a provider — it
  does on this machine). The choice is remembered; decryption reads the cipher
  from the note, so the menu never has to match.
- Scramble: same dialog, tick "Scramble without a phrase" — no phrase, no
  prompt to read it back, status reads "Scrambled Text". Header is
  `EAN/2/<cipher>/none/0/0`.
- Help: F1 opens the topic window (nine pages); About has the joke registration.
- Decrypt: Action | Decrypt (Ctrl+D), parses the envelope, prompts for the
  phrase (except for scrambled notes), restores the text; wrong phrase and
  tampering both fail cleanly.
- Old notes: format version 1 (no cipher field) still opens; the fixture is
  `docs\sample-note-v1.txt`.
- Editor: undo stack, cut/copy/paste/delete/select-all, font/colour/wrap
  options persisted to `EncryptANote.ini` beside the EXE.
- Text Properties dialog, About dialog, F1 quick help.
- `tools\EanTest.exe`: 68 checks — structure, base64, every available cipher
  (round trip, wrong phrase, tampering, header), 1 MB body, AAD binding,
  missing banners, parsing leniency, scramble mode, v1 compatibility.
  **All pass.**
- `tools\UiSmoke.exe`: 17 checks on the form state machine — byte counts,
  selected-byte counts, Normal/Encrypted/Scrambled label, button enable rules,
  cipher menu contents. **All pass.**
- `docs\sample-note.txt`: a v2 protected note, phrase
  **correct horse battery staple**, for a five-second manual check
  (File | Open, then Action | Decrypt).
- `docs\sample-note-cbc.txt`: the same phrase, encrypted with CBC+HMAC, to show
  the menu and the header doing their job.
- `docs\sample-note-v1.txt`: a format-1 note, kept as the compatibility fixture.
- `docs\sample-scrambled.txt`: a scrambled note; opens with no phrase at all.

## What is not done

1. **UI commands untested by automation.** The engine and the form state machine
   have harnesses (`EanTest`, `UiSmoke`); the modal commands (encrypt/decrypt
   wiring, confirmations, undo coalescing) are hand-checked only.
2. **DPI verified at 96 DPI only.** The code now scales icons, status panels and
   the window floor with `Screen.PixelsPerInch`, but this machine runs at 96 DPI,
   so 125 %/150 % is reasoned-about rather than measured. `EAN_ICON_PIXELS=24`
   exercises the 2x icon path for a visual check.
3. **`COT.HLP` not decoded.** WinHelp 3.x phrase compression; the behaviour spec
   was built from the form resources and the message strings instead.

## The registration joke

About | Register... takes a name and a key, validates it and stores the name in
`EncryptANote.ini`; the About box then shows `<name>  Registered` in green,
and the window title and About heading become `Encrypt-A-Note Pro`.
Nothing else unlocks, and the dialog says so.

The key is the scheme from the owner's AI PROJECT (`ActivationKey.pas`):
`NB-XXXXXXXX-XXXX`, a salted FNV-style hash of the upper-cased name, so the
existing `KeyMaker.exe` produces matching keys.  Ported line for line into
`src\Ean.Registration.pas`; `tools\EanTest.exe` checks it against vectors
computed independently in Python.

## Numbers

- Default KDF cost measured on this machine: **600 000 iterations ≈ 0.75 s** per
  encrypt or decrypt. The UI sets an hourglass for the duration.
- Window: 736 × 519 default, minimum 736 × 380 (the toolbar sets the floor),
  both scaled by `Screen.PixelsPerInch`.
  Word wrap is on by default.
- EXE: 2.76 MB. A release build (`build.bat release`) removes DCU debug info and
  turns optimisation on but the linked image stays the same size — Delphi's VCL
  is statically linked, and the icon resources alone are 77 KB.

## Build

```
build.bat              brcc32 + dcc32 for app, tests, UiShot
tools\EanTest.exe      ALL PASS expected
tools\UiSmoke.exe      ALL PASS expected
tools\UiShot.exe dir   renders ui-main/password/properties/about.png
```

## Launch

Double-click **`run-encryptanote.bat`**, not the EXE. The workspace carries an
inheritable Low integrity label so the sandboxed build can write to it, and
Windows will not start a Low-labelled binary from Explorer. The launcher raises
just the EXE to Medium, starts it, then resets it to Low for the next build.

If a build fails with `F2039 Could not create output file`, the app is still
running — close it and rebuild.

## Building in the IDE (RAD Studio 12)

Opening `src\EncryptANote.dpr` in the IDE works — it is plain VCL with no custom
compiler flags. Three things to know before you do:

1. **The IDE adds files.** A `.dproj`, `.dproj.local`, `.identcache` and `.dsk`
   appear. None of them break `build.bat`, which keeps calling `dcc32` directly
   and ignores them — but two build systems drift, so treat one as canonical.
   `build.bat` is what the test tools are built against.
2. **Output directory decides the permission problem.** The IDE's default
   output (`.\Win32\Debug\`) lives inside `G:\Deepseek`, whose inherited Low
   integrity label the new EXE inherits as well — Explorer would refuse to
   launch it exactly like the current build. Point
   *Project Options → Building → Delphi Compiler → Output directory* at a folder
   **outside** `G:\Deepseek` (e.g. `C:\Users\<you>\Documents\EncryptANote\bin`)
   and the EXE is created at Medium, so it launches by double-click with no
   launcher script. The label comes from the folder the file is born in.
3. **Do not use Project Options → Application → Icon.** That dialog rewrites
   `EncryptANote.res` and would drop the manifest and the version block. Put the
   icon in `EncryptANote.rc` and let `brcc32` own the `.res`; see
   `src\icons\README.md`.

## Icons

Done. The toolbar uses the MOCK2 set, compiled into the EXE as `RCDATA`
(`src\icons.rc` -> `icons.res`, linked by `MainForm.pas`); the application icon
is the yellow padlock (`imageres 055`), linked as `MAINICON` from `appicon.res`.
Mapping and the change procedure: `src\icons\README.md`.

Two quirks worth remembering:

- `brcc32` 5.40 in this RAD Studio fails with "Allocate failed" on **every**
  `ICON` statement, including RAD Studio's own .ico files. So `appicon.res` is
  generated directly by `tools\make_icon_res.py` instead of compiled.
- A bitmap glyph on a disabled `TSpeedButton` renders as a near-invisible
  engraving, and its caption fades with it — the toolbar looked empty on a new
  document. Fix: commands stay enabled and explain themselves when they cannot
  act (deviation D10 in `docs\BEHAVIOUR.md`).

## Next session, in order

1. Write the help (in-app window or HTML), wire F1/Contents.
2. Release build: add the `-$D- -$L-` target, rerun both suites against it, and
   do the IDE build into a folder outside `G:\Deepseek` for a launchable copy.
3. Add form-level tests: drive `TfrmMain` headlessly through encrypt → decrypt
   → undo and assert the memo text and button states.
4. DPI pass.
