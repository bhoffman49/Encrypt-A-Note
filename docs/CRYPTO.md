# ENCRYPT-A-NOTE — cryptography and envelope format

Status: **decided** (2026-12-07). This document is normative for version 1.

## 1. The decision: PBKDF2, not Argon2id

| Option | Verdict |
|---|---|
| Argon2id | **No.** Needs BLAKE2b + Argon2 core in Delphi: roughly 1 500 lines of fresh, unaudited crypto in a program that is not otherwise a crypto library. The original constraint ("no third-party DLL") rules out libsodium/argon2.dll. |
| PBKDF2-HMAC-SHA256 via CNG | **Yes.** `BCryptDeriveKeyPBKDF2` ships with Windows, is constant-time and well-tested, and the whole call is ten lines. |

Argon2id remains the plan for format version 2, behind the same header field:
the envelope names its own KDF, so a v2 writer can emit `argon2id` and a v1
reader can say "newer note" instead of guessing.

Parameters: **600 000 iterations** (OWASP's 2023 floor for PBKDF2-SHA256),
16-byte random salt, 32-byte derived key. Measured on this machine: **≈0.75 s**
per encrypt or decrypt, and it is the only slow step in the program (the UI
shows an hourglass for its duration).

Honest limits: PBKDF2 is GPU-friendly. A well-funded attacker gets perhaps
10^4–10^5 guesses/second/GPU against 600 k iterations. It resists an office
adversary and a stolen laptop; it does not resist a targeted cracking rig with a
weak passphrase. Argon2id would raise that cost by necessity of memory, not by
iteration count — which is exactly why it is the v2 plan.

## 2. Ciphers

The build offers three authenticated constructions, selectable from the
drop-down in the toolbar. All of them run through Windows CNG (`bcrypt.dll`).

| Name in the header | Menu label | Key | Nonce | Tag | Construction |
|---|---|---|---|---|---|
| `aes-256-gcm` | AES-256-GCM (recommended) | 256 bits | 12 B | 16 B | `BCRYPT_AES_ALGORITHM`, `ChainingModeGCM` |
| `aes-256-cbc-hmac` | AES-256-CBC + HMAC-SHA256 | 512 bits (32+32) | 16 B | 32 B | AES-CBC/PKCS7, then HMAC-SHA256 over `AAD ‖ IV ‖ ciphertext` |
| `chacha20-poly1305` | ChaCha20-Poly1305 | 256 bits | 12 B | 16 B | `BCRYPT_CHACHA20_POLY1305_ALGORITHM` |

Why more than one: GCM is the right default (one pass, hardware accelerated).
CBC+HMAC is the construction everything else on the planet can also do, and it
is a genuinely different design — encrypt-then-MAC with two keys split from one
derived key. ChaCha20-Poly1305 is the AEAD for machines without AES
acceleration. The menu only lists a cipher when `BCryptOpenAlgorithmProvider`
succeeds for it, so a Windows build without a ChaCha20 provider silently shows
two entries instead of failing at encryption time.

The choice affects **encryption only**. The note records its cipher in the
header, so decryption always uses the right one — a note made with CBC opens
even when the menu says GCM.

Why authenticated everywhere: a wrong passphrase fails cleanly instead of
yielding plausible garbage, and tampering is detectable. No CRC line is needed
or written — the tag *is* the integrity check.

### CBC + HMAC details

- Key is 512 bits from PBKDF2: bytes 0–31 encrypt, bytes 32–63 authenticate.
- Plaintext is PKCS#7 padded to the AES block size; the IV is the 16-byte nonce.
- `tag = HMAC-SHA256(macKey, AAD ‖ IV ‖ ciphertext)`, compared in constant time.
- Decryption verifies the tag **before** it touches the ciphertext, so padding
  errors are only reachable with a valid tag.
- CNG overwrites the IV buffer with the last cipher block while chaining, so the
  IV is copied before every call — otherwise the MAC computed after encryption
  would cover a different IV than the one in the note. (Found by a failing test;
  see the comment in `EanCbcRaw`.)

### AAD binding

The header line names the cipher, the KDF and the cost, and it is the AAD:

| Note says | Attacker rewrites to | Result |
|---|---|---|
| `aes-256-gcm` | `aes-256-cbc-hmac` | tag fails |
| `600000` | `1000` | tag fails (and below the floor) |
| `pbkdf2-sha256` | `none` | tag fails |

The parameter line is authenticated without storing a second copy of it.

Post-quantum: a passphrase tool has no key exchange, so there is nothing to
protect with ML-KEM. The correct statement is key strength — AES-256 retains
roughly 128-bit security against Grover's algorithm. The UI says exactly that;
it does not claim a post-quantum algorithm.

## 2a. Scramble-only mode (no passphrase)

The original let you encrypt with an empty password ("if desired"). That mode is
back, because two people who cannot share a secret still get something useful:
text that cannot be read by whoever intercepts it, unless they have this
program.

| | Passphrase note | Scrambled note |
|---|---|---|
| Header (v2) | `EAN/2/<cipher>/pbkdf2-sha256/600000/256` | `EAN/2/<cipher>/none/0/0` |
| Key | PBKDF2 from the phrase | fixed public constant, `ENCRYPT-A-NOTE/SCRAMBLE/V1` repeated to the cipher's key size |
| Salt | used | present but unused |
| Nonce | random per note | random per note |
| Decrypt prompt | yes | no — it opens on its own |
| Protects against | someone who has the text | someone who has the text **and not the program** |

It is still an authenticated cipher (whichever the menu selected), so the tag
still detects tampering and a truncated or edited scramble fails loudly instead
of yielding rubbish. What it is not is confidentiality against anyone who knows
the format — the key is in the source and always has been. The checkbox in the
dialog says so in as many words, and the status bar calls the result
`Scrambled Text`, not `Encrypted Text`.

Two notes of the same text produce different ciphertext (random nonce), and a
scrambled header cannot be rewritten into a protected one: the header is the
AAD, so the tag would fail.

## 3. Envelope grammar

```
envelope      := banner-start EOL header EOL keys EOL body EOL banner-end EOL
banner-start  := 70-column banner, name ENCRYPT-A-NOTE, label " START  "
banner-end    := 70-column banner, name ENCRYPT-A-NOTE, label "  END   "
header v2     := "EAN/2/" cipher "/" kdf "/" p1 "/" p2
header v1     := "EAN/1/" kdf "/" p1 "/" p2          (legacy; GCM implied)
keys          := "salt=" b64salt " nonce=" b64nonce
body          := base64( ciphertext || tag ), wrapped at 64 columns
```

Real output (`docs\sample-note.txt`, phrase *correct horse battery staple*; the
body is shortened here):

```
********************** START  ENCRYPT-A-NOTE *************************
EAN/2/aes-256-gcm/pbkdf2-sha256/600000/256
salt=Yxe5mLnaJhEZRqdETR1h9A== nonce=02ZxrxJFZYAEYqh3
Kz1l...64 columns...
**********************  END   ENCRYPT-A-NOTE *************************
```

### Fields

| Field | v2 meaning |
|---|---|
| `version` | `2` written, `1` still read. Anything else is a "newer note" error. |
| `cipher` | `aes-256-gcm`, `aes-256-cbc-hmac` or `chacha20-poly1305`. Unknown → "newer note" error. |
| `kdf` | `pbkdf2-sha256` or `none`. ASCII, case-insensitive. Unknown → "newer note" error. |
| `p1` | PBKDF2 iteration count, decimal, 100 000 ≤ p1 ≤ 10 000 000. `0` for `none`. |
| `p2` | Derived key length in bits: 256 for GCM/ChaCha, 512 for CBC+HMAC, `0` for `none`. |
| `salt` | standard base64, decoded length 16 |
| `nonce` | standard base64, decoded length 12 (GCM, ChaCha) or 16 (CBC) |

`p1`/`p2` are read from the note, not from the program's defaults: a note made
when the default was 600 000 keeps opening after the default rises.

A v1 note has no cipher field; readers take `aes-256-gcm` for it. That is why
`docs\sample-note-v1.txt` still opens and is part of the test suite.

### Banners

Fixed width **70 columns**, computed — never typed twice in the source:

```
cols = '*' * 22 + label + NAME + ' '   then padded with '*' to 70
label(" START  ")  ->  "********************** START  ENCRYPT-A-NOTE *************************"
label("  END   ")  ->  "**********************  END   ENCRYPT-A-NOTE *************************"
```

Both lines are generated by one function from `NAME`; a test asserts both are
exactly 70 characters and contain `NAME` exactly once.

### Parsing rules (deliberate leniency)

- Leading/trailing blank lines are ignored; CR, LF and CRLF all accepted.
- Banner comparison: case-insensitive, runs of spaces equivalent, leading and
  trailing spaces trimmed. The name must be `ENCRYPT-A-NOTE` and the words
  START/END must be in the right place.
- Header comparison: field-wise, spaces around `/` ignored, `kdf` case-insensitive.
- Body: base64 decoding ignores whitespace; padding optional (both padded and
  unpadded accepted on read, padded written).
- Strict: `version` must be `1` or `2`; decoded salt must be 16 bytes; the nonce
  must match the cipher (12 or 16); the key length must match the cipher
  (256 or 512 bits).

## 4. Key material handling

- The passphrase is held in a `TEdit` (masked) and converted to UTF-8 bytes for
  CNG. `SecureZeroMemory` is not available to link against: it is absent from
  both `kernel32.dll` and `ntdll.dll` on a current Windows install, so there is
  no DLL export of that name to bind to. The byte buffer is instead zeroed with
  `FillChar`, called through a procedural variable rather than directly, so the
  compiler cannot see at the call site that the write is about to be discarded
  and treat it as dead — the same reasoning `SecureZeroMemory` is built on, done
  in Pascal. This is `EanWipe` in `Ean.Crypto.pas`.
- On dialog close, the password dialog overwrites the typed phrase in the Edit
  control with filler before clearing it, so a freed window-text buffer holds
  filler, not the phrase. Delphi strings are not reliably zeroable and this is
  best effort, not a guarantee — no promise is made about the passphrase
  surviving in freed heap pages.
- The derived key lives in a CNG key handle, not in Pascal memory. The handle is
  destroyed in a `finally`.
- Plaintext is never written to disk unless the user saves it; no temp file and
  no swap of the envelope. (1.24 wrote `~COT~TMP.TMP`; this build does not.)

## 5. Test vectors (v1 acceptance)

1. Round trip: ASCII text, passphrase `correct horse battery staple`.
2. Round trip: UTF-8 (accented, CJK, emoji), ensuring byte count not char count.
3. Round trip: 1 MB body (no cap).
4. Wrong passphrase → clean failure, memo unchanged.
5. Flip one base64 character in the body → tag failure.
6. Edit `600000` → `1000` in the header → tag failure (AAD binding).
7. Truncate the body → tag failure.
8. Missing END banner → parse error, not a crash.
9. CRLF and LF envelopes both parse; envelope with extra blank lines parses.
10. Banner generator: 70 columns, name once, for both labels.
11. Scrambled note: header `…/none/0/0`, opens with no phrase, opens even if a
    phrase is typed, still authenticates, and cannot be relabelled as a
    password-protected note.
12. Each available cipher: round trip, wrong phrase, flipped byte, and a header
    that names it.
13. Cipher relabel (`aes-256-gcm` → `aes-256-cbc-hmac`) → tag failure.
14. A version 1 note still opens and reads as encrypted.

All of the above are in `tools\EanTest.dpr` and pass (68 checks).
