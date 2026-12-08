# ENCRYPT-A-NOTE — behaviour specification

Derived from `COT32.EXE` 1.24 (forms, string table, short-cuts), `README.TXT`,
`WHATSNEW.TXT` and the screenshots. Numbered so the test list can cite them.
"Must" = parity with the original unless the deviation table says otherwise.

## 1. Document states

| State | Meaning | `pan_TextType` | Encrypt | Decrypt |
|---|---|---|---|---|
| Empty | memo holds no characters | ` Normal Text` | off | off |
| Normal | text that is not an envelope | ` Normal Text` | on | on* |
| Encrypted | a START banner with a `pbkdf2-sha256` header | ` Encrypted Text` | on (confirm) | on (asks phrase) |
| Scrambled | a START banner with a `none` header | ` Scrambled Text` | on (confirm) | on (no phrase) |

\* Decrypt on non-envelope text is allowed and answers with the header error;
the button is enabled whenever there is text, as in the original.

State is revised on every change (`OnChange`) by testing the first non-blank
line against the START banner, then the header line for the KDF name. Filtering
costs nothing at these sizes.

## 2. Start-up (B1–B4)

- B1. Load `EncryptANote.ini` beside the executable: font name/size/colour/
  bold/italic, background colour, word-wrap flag, cipher, window size. Missing
  or invalid values fall back to the defaults: `Consolas` 10pt, black on window
  colour, **word wrap on**, AES-256-GCM, 736 × 519.
- B2. Window caption is the product name only; no document name is displayed in
  1.24 and none is added.
- B3. Memo empty, status ` 0 bytes`, type ` Normal Text`, caret in the memo.
- B4. Toolbar and menu commands are always enabled. Each one checks its own
  precondition and explains when it cannot act (B14–B18, B40, B50), rather than
  being greyed out: a disabled `TSpeedButton` renders its bitmap glyph as a
  faint engraving, which left the toolbar looking empty on a new document
  (deviation D10).

## 3. Command surface (B10–B29)

Every command is reachable from both the menu and a toolbar button where the
original had one. "Precondition" below means *what the command needs in order to
do anything*; the command itself is always available and shows the stated
message when the condition is not met (deviation D10).

| # | Command | Shortcut | Precondition | Effect |
|---|---|---|---|---|
| B10 | New | Ctrl+N | — | if text: confirm `Clear text for new document?`; clear, state Empty, undo cleared |
| B11 | Open File | Ctrl+O | — | if text: confirm `Replace existing text with the contents of the selected file?`; file dialog; load as text; state from content |
| B12 | Save File As | Ctrl+S | text | dialog, default ext `ean`, filter `Encrypt-A-Note (*.ean)\|*.ean\|Text (*.txt)\|*.txt\|All Files (*.*)\|*.*`; write memo as text (CRLF) |
| B13 | Exit | — | — | if text: offer save? (1.24 does not prompt; it just exits) — exit |
| B14 | Undo | Ctrl+Z | stack non-empty | restore previous snapshot; message `No action can be undone at this time.` when empty |
| B15 | Cut | Ctrl+X | selection | cut to clipboard; message `You must select some text to cut to the clipboard.` |
| B16 | Copy | Ctrl+C | selection | copy; message `You must select some text to copy to the clipboard.` |
| B17 | Paste | Ctrl+V | clipboard text | insert at caret; message `The clipboard contains no text that can be pasted.` |
| B18 | Delete | Ctrl+Del | selection | clear selection; message `You must select some text to delete.` |
| B19 | Select All | — | text | select all |
| B20 | Font | — | — | font dialog, limits 6–32 pt (as `fdLimitSize`), applies to memo, saved |
| B21 | Text Colour | — | — | colour dialog, memo foreground, saved |
| B22 | Background Colour | — | — | colour dialog, memo background, saved |
| B23 | Word Wrap | — | — | toggle, checked state persisted |
| B24 | Text Properties | Ctrl+T | text | show the properties dialog (§5) |
| B25 | Contents | F1 | — | the help window: nine topics, topic list on the left, read-only text on the right |
| B26 | About | — | — | about box |
| B27 | Encrypt | Ctrl+E | text | §4 |
| B28 | Decrypt | Ctrl+D | text | §4 |
| B29 | Clipboard/keyboard | — | — | memo is a plain editor: typing, arrows, selection, scrollbars |
| B30 | Cipher drop-down | — | — | picks the cipher used by **Encrypt**; lists only ciphers this machine has a provider for; choice persisted; does not affect decryption, which reads the cipher from the note |

Undo snapshots are taken before every mutation that is not a single keystroke
(encrypt, decrypt, paste, cut, delete, open, new) and coalesced for typing
(one snapshot per 500 ms of typing, capped at 32 entries). 1.24 restores the
whole buffer; the same model is used.

## 4. Encrypt (B40–B49)

- B40. No text → `There is no text to encrypt.` and stop.
- B41. Already a note (state = Encrypted or Scrambled) → confirm
  `This text is already encrypted.  Are you sure you want to encrypt it again?`
  No → stop.
- B42. Show the passphrase dialog in *enter* mode. A phrase is required (min 1
  character, 1024 max) **unless** "Scramble without a phrase" is ticked; ticking
  it disables the phrase field and shows the warning (B42a). Cancelling aborts.
- B42a. Scramble mode: the note is encrypted with a fixed public key, so anyone
  holding Encrypt-A-Note can read it. The dialog says so, the status bar then
  reads ` Scrambled Text`, and Text Properties reports `none`. This is the
  original's "password-protect (if desired)" behaviour, kept as an explicit
  choice rather than an empty box.
- B43. Otherwise show the dialog again in *confirm* mode. Mismatch →
  `The phrases entered do not match.` and restart at B42.
- B44. Derive the key (PBKDF2-HMAC-SHA256, 600 000 iterations, 16-byte random
  salt) — or use the public scramble key — then encrypt UTF-8 text with the
  cipher selected in the drop-down (AES-256-GCM by default, CBC+HMAC or
  ChaCha20-Poly1305 if offered), and build the envelope (§6).
- B45. Replace the memo contents with the envelope, caret to 0, state Encrypted.
- B46. Any failure (CNG error, allocation) → error dialog naming the operation;
  memo unchanged.
- B47. The text to encrypt is the whole memo, not the selection.
- B48. Trailing CRLF is preserved: the memo text is taken verbatim (LF is
  normalised to CRLF by the memo before encryption and back on decrypt).
- B49. No size cap. (1.24 capped at 22,528 bytes; see the deviation table.)

## 5. Decrypt (B50–B59)

- B50. No text → `There is no text to decrypt.`
- B51. Envelope parse (lenient: case, surrounding blank lines, `\r\n`/`\n`,
  extra spaces):
  - banners missing → `The header and footer lines are not present.  This text
    does not appear to be encrypted.`
  - name/version not understood → `The header line is not valid.  Unable to
    decrypt this text.`
  - KDF/cipher unknown → `This note was written by a newer version of
    Encrypt-A-Note.  Upgrade to read it.`
  - cipher named but this machine has no provider for it → `The note header
    describes parameters this version cannot use.`
- B52. If the header names a KDF other than `none`, prompt
  `This note is password-protected.  Enter phrase:`; cancel aborts. A scrambled
  note (`none`) opens without any prompt.
- B53. GCM tag mismatch (wrong phrase or damaged text) → `The phrase is wrong,
  or the note has been altered.` Nothing is replaced.
- B54. Malformed base64/hex → `The note is damaged and could not be read.`
- B55. On success replace the memo with the plaintext, caret to 0, state Normal.
- B56. Plaintext that itself looks like an envelope stays as decrypted text; no
  recursive decryption.
- B57. The CRLF of the decrypted text is normalised to the memo's line endings;
  no other transformation (no trimming, no case folding).
- B58. Decrypt never writes a partial result.
- B59. The header's KDF field is the only public difference between a protected
  and a scrambled note. It says which one it is — it never contains key
  material, and a scrambled header cannot be rewritten into a protected one
  without breaking the tag.

## 6. Envelope (B60–B64)

See `CRYPTO.md` for the normative grammar. Behavioural points:

- B60. Wrapping: `TW` = 64 columns for the body; the reader accepts any wrap.
- B61. Line endings written: CRLF. Read: any.
- B62. The envelope is plain 7-bit ASCII; anything else in the body is an error.
- B63. Blank lines before/after the envelope are ignored on read; they are not
  written.
- B64. The banners are generated from one constant, never typed twice.

## 7. Status bar (B70–B73)

- B70. `pan_Bytes` shows ` <n> bytes` (singular ` 1 byte`) for the full memo
  length in bytes (UTF-8), matching the original's character count for ASCII.
- B71. While a selection exists it shows ` <n> bytes selected` instead.
- B72. `pan_TextType` shows ` Normal Text`, ` Encrypted Text` or
  ` Scrambled Text`.
- B73. Updates happen on `OnChange`, `OnKeyUp`, `OnMouseUp` and after every
  command — any path that can change text or selection.

## 8. Window and settings (B80–B84)

- B80. Initial size 736 × 519, `poDefaultPosOnly`; Windows does the cascading.
- B81. Minimum size 736 × 380: below that the toolbar (buttons, Encrypt/Decrypt,
  cipher drop-down) would clip, so the window refuses.
- B85. Word wrap is on by default and applies to notes as well as plain text:
  the envelope's fixed-width lines are only folded on screen, never in the
  buffer, so copying or encrypting still sees the original line breaks.
- B82. Settings are written on close (and after each Options change, so a crash
  cannot lose them).
- B83. No registry use, no documents list, no recent-files menu (1.24 has none).
- B84. High-DPI: the form scales with the monitor; the original was 96 DPI only.

## 9. Deviations from 1.24 (deliberate, all documented in the code)

| # | Original | Rebuild | Why |
|---|---|---|---|
| D1 | 22,528-byte cap | none | fixed-buffer artefact; a note is text, not a memo pad |
| D2 | password uppercased, 45 chars | case-sensitive, 1024 chars | uppercasing throws away entropy |
| D3 | CRC line | GCM tag | authenticated encryption |
| D4 | `CoT/0124/03/8/86` header | `EAN/1/<kdf>/<params>` | versioned, self-describing |
| D5 | registration, nag screen, reg code | absent | not that kind of program |
| D6 | WinHelp | in-app About/help text | WinHelp is removed from Windows |
| D7 | TD32-era bitmap glyphs | vector glyphs, high-DPI | looks like a 2026 app |
| D8 | empty phrase = scramble only, silently | scramble is a tick box that says what it does | the mode is useful; a silent empty box is how people send plaintext thinking it is secret |
| D9 | hidden `Encrypt With Specific Method` menu, two "methods" with no names | visible cipher drop-down naming the actual algorithm | 1.24's choice was opaque; this one is auditable and recorded in the note |
| D10 | buttons greyed out when unavailable | always enabled, explain on click | a disabled `TSpeedButton` draws a bitmap glyph as a near-invisible engraving, so the toolbar looked blank on a new document |
