/// <summary>
///   The ENCRYPT-A-NOTE envelope: banners, header, key line, wrapped body.
///   Builds and parses the text format described in docs\CRYPTO.md.
/// </summary>
unit Ean.Envelope;

interface

uses
  System.SysUtils,
  Ean.Crypto,
  Ean.Suites,
  Ean.Base64;

const
  EanName          = 'ENCRYPT-A-NOTE';
  /// <summary> Version written by this build. </summary>
  EanFormatVersion = 2;
  /// <summary> Version still read: no cipher field, AES-256-GCM implied. </summary>
  EanFormatLegacy  = 1;
  EanKdfName       = 'pbkdf2-sha256';
  /// <summary> KDF name for a note with no passphrase: scrambled, not secret. </summary>
  EanKdfNone       = 'none';
  EanBannerWidth   = 70;
  EanBodyWrap      = 64;
  EanFileExt       = 'ean';
  EanStartLabel    = ' START  ';
  EanEndLabel      = '  END   ';
  /// <summary> Key used by scrambled notes: fixed, public, repeated to length. </summary>
  EanScrambleKey   = 'ENCRYPT-A-NOTE/SCRAMBLE/V1';

type
  /// <summary> Why a note could not be opened; the UI maps these to text. </summary>
  TEanOpenStatus = (osOk, osNotANote, osBadHeader, osNewer, osDamaged,
    osWrongPhrase, osBadParams);

  /// <summary> What the editor currently holds. </summary>
  TEanFlavour = (efPlain, efEncrypted, efScrambled);

  TEanEnvelope = record
    Header: string;        // canonical, exactly as authenticated
    Cipher: string;        // 'aes-256-gcm', 'aes-256-cbc-hmac', ...
    Kdf: string;           // 'pbkdf2-sha256' or 'none'
    Iterations: Integer;
    KeyBits: Integer;
    Salt: TBytes;
    Nonce: TBytes;
    Sealed: TBytes;        // ciphertext followed by the authentication tag
  end;

/// <summary> One banner line, 70 columns, both generated from EanName. </summary>
function EanBanner(const ALabel: string): string;
function EanStartBanner: string;
function EanEndBanner: string;

/// <summary>
///   Encrypts Plain and returns the complete envelope text (CRLF).
///   An empty passphrase produces a scrambled note: anyone with this program
///   can read it.  That is the point of the mode, not a weakness in the code.
/// </summary>
function EanBuildNote(const Plain: TBytes; const Passphrase: string;
  Iterations: Integer = EanDefaultIterations;
  const Cipher: string = EanCipherAesGcm): string;

/// <summary> True when the text starts with a START banner for this product. </summary>
function EanLooksLikeNote(const Text: string): Boolean;

/// <summary> Encrypted (needs a phrase) or scrambled (does not). </summary>
function EanFlavourOf(const Text: string): TEanFlavour;

/// <summary> Parses an envelope without decrypting it. </summary>
function EanParseNote(const Text: string; out Env: TEanEnvelope;
  out Status: TEanOpenStatus; out Detail: string): Boolean;

/// <summary> Parses and decrypts. On failure Plain is empty and Status says why. </summary>
function EanOpenNote(const Text, Passphrase: string; out Plain: TBytes;
  out Status: TEanOpenStatus; out Detail: string): Boolean;

/// <summary> The public key material a scrambled note uses, of the needed size. </summary>
function EanScrambleKeyBytes(Size: Integer): TBytes;

/// <summary> Status as a user-facing sentence. </summary>
function EanStatusText(Status: TEanOpenStatus): string;

implementation

uses
  Winapi.Windows;

const
  LeftStars = 22;

function EanBanner(const ALabel: string): string;
var
  Head: string;
  Pad: Integer;
begin
  Head := StringOfChar('*', LeftStars) + ALabel + EanName + ' ';
  Result := Head;
  Pad := EanBannerWidth - Length(Head);
  if Pad > 0 then
    Result := Head + StringOfChar('*', Pad);
end;

function EanStartBanner: string;
begin
  Result := EanBanner(EanStartLabel);
end;

function EanEndBanner: string;
begin
  Result := EanBanner(EanEndLabel);
end;

/// Collapses whitespace, trims, uppercases: the comparison form of a line.
function Squash(const S: string): string;
var
  I: Integer;
  PrevSpace: Boolean;
begin
  Result := '';
  PrevSpace := True;
  for I := 1 to Length(S) do
  begin
    if CharInSet(S[I], [' ', #9]) then
    begin
      if not PrevSpace then
        Result := Result + ' ';
      PrevSpace := True;
    end
    else
    begin
      Result := Result + UpCase(S[I]);
      PrevSpace := False;
    end;
  end;
  Result := Trim(Result);
end;

function LooksLikeBanner(const Line: string; const ALabel: string): Boolean;
var
  S, Want: string;
begin
  S := Squash(Line);
  Want := Squash(EanBanner(ALabel));
  if S = Want then
    Exit(True);
  // Lenient fallback for mail clients that rewrapped the stars: require the
  // marker word and the product name, in order, surrounded by stars.
  if (Length(S) < 2) or (S[1] <> '*') or (S[Length(S)] <> '*') then
    Exit(False);
  Result := (Pos(Squash(ALabel), S) > 0) and (Pos(EanName, S) > 0);
end;

function LinesOf(const Text: string): TArray<string>;
var
  I, N, Start, Len: Integer;
begin
  Len := Length(Text);
  SetLength(Result, 64);
  N := 0;
  Start := 1;
  I := 1;
  while I <= Len + 1 do
  begin
    if (I > Len) or (Text[I] = #10) or (Text[I] = #13) then
    begin
      if N = Length(Result) then
        SetLength(Result, N * 2);
      Result[N] := Copy(Text, Start, I - Start);
      Inc(N);
      { CRLF counts as one break }
      if (I < Len) and (Text[I] = #13) and (Text[I + 1] = #10) then
        Inc(I);
      Start := I + 1;
    end;
    Inc(I);
  end;
  SetLength(Result, N);
end;

/// Next line of Text starting at Pos (1-based); advances Pos past the break.
/// False when the text is exhausted.  Lets callers read just the first lines
/// of a large note without splitting all of it.
function NextLine(const Text: string; var Pos: Integer; out Line: string): Boolean;
var
  Len, Start: Integer;
begin
  Len := Length(Text);
  Result := Pos <= Len;
  if not Result then
  begin
    Line := '';
    Exit;
  end;
  Start := Pos;
  while (Pos <= Len) and (Text[Pos] <> #10) and (Text[Pos] <> #13) do
    Inc(Pos);
  Line := Copy(Text, Start, Pos - Start);
  if Pos <= Len then
  begin
    if (Text[Pos] = #13) and (Pos < Len) and (Text[Pos + 1] = #10) then
      Inc(Pos);
    Inc(Pos);
  end;
end;

/// Next line that is not blank.
function NextNonBlank(const Text: string; var Pos: Integer; out Line: string): Boolean;
begin
  repeat
    Result := NextLine(Text, Pos, Line);
  until (not Result) or (Trim(Line) <> '');
end;

function EanLooksLikeNote(const Text: string): Boolean;
var
  P: Integer;
  Line: string;
begin
  P := 1;
  Result := NextNonBlank(Text, P, Line) and LooksLikeBanner(Line, EanStartLabel);
end;

function EanFlavourOf(const Text: string): TEanFlavour;
var
  P: Integer;
  Line, Header: string;
begin
  Result := efPlain;
  P := 1;
  { Only the first two non-blank lines matter; never split the whole body. }
  if not NextNonBlank(Text, P, Line) then
    Exit;
  if not LooksLikeBanner(Line, EanStartLabel) then
    Exit;
  Result := efEncrypted;
  if NextNonBlank(Text, P, Header) then
    if Pos('/' + UpperCase(EanKdfNone) + '/', UpperCase(Trim(Header))) > 0 then
      Result := efScrambled;
end;

function CanonicalHeader(Version: Integer; const Cipher, Kdf: string;
  Iterations, KeyBits: Integer): string;
begin
  if Version = EanFormatLegacy then
    Result := Format('EAN/%d/%s/%d/%d',
      [Version, LowerCase(Kdf), Iterations, KeyBits])
  else
    Result := Format('EAN/%d/%s/%s/%d/%d',
      [Version, LowerCase(Cipher), LowerCase(Kdf), Iterations, KeyBits]);
end;

function SplitHeader(const Line: string; out Version: Integer;
  out Cipher, Kdf: string; out Iterations, KeyBits: Integer;
  out Detail: string): Boolean;
var
  Parts: TArray<string>;
  I, Count: Integer;
  P: Integer;
begin
  Result := False;
  Detail := '';
  Cipher := '';
  Parts := Line.Split(['/']);
  Count := 0;
  for I := 0 to High(Parts) do
    if Trim(Parts[I]) <> '' then
    begin
      Parts[Count] := Trim(Parts[I]);
      Inc(Count);
    end;
  if Count < 5 then
  begin
    Detail := Format('expected at least 5 fields, found %d', [Count]);
    Exit;
  end;
  if not SameText(Parts[0], 'EAN') then
  begin
    Detail := 'not an EAN header';
    Exit;
  end;
  if not TryStrToInt(Parts[1], Version) then
  begin
    Detail := 'version is not a number';
    Exit;
  end;

  { v1: EAN/1/<kdf>/<iterations>/<bits>          (AES-256-GCM implied)
    v2: EAN/2/<cipher>/<kdf>/<iterations>/<bits> }
  if Version = EanFormatLegacy then
  begin
    if Count <> 5 then
    begin
      Detail := Format('version 1 header has %d fields, expected 5', [Count]);
      Exit;
    end;
    Cipher := EanCipherAesGcm;
    P := 2;
  end
  else
  begin
    { A newer version may have a different layout: report it as newer, not
      as a malformed header. }
    if (Version > EanFormatVersion) and (Count >= 6) then
    begin
      Cipher := Parts[2];
      Kdf := '';
      Iterations := 0;
      KeyBits := 0;
      Result := True;
      Exit;
    end;
    if Count <> 6 then
    begin
      Detail := Format('version %d header has %d fields, expected 6',
        [Version, Count]);
      Exit;
    end;
    Cipher := Parts[2];
    P := 3;
  end;

  Kdf := Parts[P];
  if not TryStrToInt(Parts[P + 1], Iterations) then
  begin
    Detail := 'iteration count is not a number';
    Exit;
  end;
  if not TryStrToInt(Parts[P + 2], KeyBits) then
  begin
    Detail := 'key length is not a number';
    Exit;
  end;
  Result := True;
end;

function ParseKeyLine(const Line: string; out Salt, Nonce: TBytes;
  out Detail: string): Boolean;
var
  Parts: TArray<string>;
  I: Integer;
  P: Integer;
  Key, Value: string;
  HaveSalt, HaveNonce: Boolean;
begin
  Result := False;
  Detail := '';
  HaveSalt := False;
  HaveNonce := False;
  Parts := Line.Split([' ', #9]);
  for I := 0 to High(Parts) do
  begin
    if Trim(Parts[I]) = '' then
      Continue;
    P := Pos('=', Parts[I]);
    if P <= 1 then
    begin
      Detail := 'key line is not name=value pairs';
      Exit;
    end;
    Key := LowerCase(Trim(Copy(Parts[I], 1, P - 1)));
    Value := Trim(Copy(Parts[I], P + 1, MaxInt));
    if Key = 'salt' then
    begin
      if not EanB64Decode(Value, Salt) then
      begin
        Detail := 'salt is not valid base64';
        Exit;
      end;
      HaveSalt := True;
    end
    else if Key = 'nonce' then
    begin
      if not EanB64Decode(Value, Nonce) then
      begin
        Detail := 'nonce is not valid base64';
        Exit;
      end;
      HaveNonce := True;
    end
    else
    begin
      Detail := 'unknown key ' + Key;
      Exit;
    end;
  end;
  if not HaveSalt then
  begin
    Detail := 'salt is missing';
    Exit;
  end;
  if not HaveNonce then
  begin
    Detail := 'nonce is missing';
    Exit;
  end;
  Result := True;
end;

function EanParseNote(const Text: string; out Env: TEanEnvelope;
  out Status: TEanOpenStatus; out Detail: string): Boolean;
var
  L: TArray<string>;
  I, First, Last, Ver, Iter, Bits: Integer;
  ExpectedNonce, ExpectedKeyBits, TagSize: Integer;
  Kdf, Cipher: string;
  BodyText: string;
begin
  Result := False;
  Detail := '';
  Status := osNotANote;
  Env := Default(TEanEnvelope);
  L := LinesOf(Text);

  First := -1;
  for I := 0 to High(L) do
    if Trim(L[I]) <> '' then
    begin
      First := I;
      Break;
    end;
  if First < 0 then
    Exit;

  Last := High(L);
  while (Last > First) and (Trim(L[Last]) = '') do
    Dec(Last);

  if not LooksLikeBanner(L[First], EanStartLabel) then
    Exit;
  Status := osBadHeader;
  if (Last <= First + 2) or not LooksLikeBanner(L[Last], EanEndLabel) then
  begin
    Detail := 'missing END banner';
    Exit;
  end;

  if not SplitHeader(Trim(L[First + 1]), Ver, Cipher, Kdf, Iter, Bits, Detail) then
    Exit;

  if (Ver <> EanFormatVersion) and (Ver <> EanFormatLegacy) then
  begin
    Status := osNewer;
    Detail := Format('format version %d', [Ver]);
    Exit;
  end;

  if not EanCipherIsKnown(Cipher) then
  begin
    Status := osNewer;
    Detail := 'unknown cipher: ' + Cipher;
    Exit;
  end;
  if not EanCipherAvailable(Cipher) then
  begin
    Status := osBadParams;
    Detail := 'this machine has no provider for ' + Cipher;
    Exit;
  end;
  ExpectedNonce := EanCipherNonceBytes(Cipher);
  ExpectedKeyBits := EanCipherKeyBytes(Cipher) * 8;
  TagSize := EanCipherTagBytes(Cipher);

  if SameText(Kdf, EanKdfNone) then
  begin
    { Scrambled note: no KDF, no key stretch. Its parameters must be zero, so
      the header cannot be made to look like a protected note or vice versa. }
    if (Iter <> 0) or (Bits <> 0) then
    begin
      Detail := 'a scrambled note must carry zeroed KDF parameters';
      Exit;
    end;
  end
  else if SameText(Kdf, EanKdfName) then
  begin
    if (Iter < EanMinIterations) or (Iter > EanMaxIterations) then
    begin
      Detail := Format('iteration count %d is out of range', [Iter]);
      Exit;
    end;
    if Bits <> ExpectedKeyBits then
    begin
      Detail := Format('%s needs a %d-bit key, header says %d',
        [Cipher, ExpectedKeyBits, Bits]);
      Exit;
    end;
  end
  else
  begin
    Status := osNewer;
    Detail := 'unknown key derivation: ' + Kdf;
    Exit;
  end;

  if not ParseKeyLine(Trim(L[First + 2]), Env.Salt, Env.Nonce, Detail) then
    Exit;
  if Length(Env.Salt) <> EanSaltBytes then
  begin
    Detail := Format('salt is %d bytes, expected %d', [Length(Env.Salt), EanSaltBytes]);
    Exit;
  end;
  if Length(Env.Nonce) <> ExpectedNonce then
  begin
    Detail := Format('nonce is %d bytes, expected %d for %s',
      [Length(Env.Nonce), ExpectedNonce, Cipher]);
    Exit;
  end;

  BodyText := '';
  for I := First + 3 to Last - 1 do
    BodyText := BodyText + L[I];
  if Trim(BodyText) = '' then
  begin
    Detail := 'body is empty';
    Exit;
  end;
  if not EanB64Decode(BodyText, Env.Sealed) then
  begin
    Status := osDamaged;
    Detail := 'body is not valid base64';
    Exit;
  end;
  if Length(Env.Sealed) < TagSize then
  begin
    Status := osDamaged;
    Detail := 'body is too short to hold an authentication tag';
    Exit;
  end;

  Env.Cipher := LowerCase(Cipher);
  Env.Kdf := LowerCase(Kdf);
  Env.Iterations := Iter;
  Env.KeyBits := Bits;
  Env.Header := CanonicalHeader(Ver, Cipher, Kdf, Iter, Bits);
  Status := osOk;
  Result := True;
end;

function EanScrambleKeyBytes(Size: Integer): TBytes;
var
  I, N: Integer;
begin
  { A fixed, public key. Anyone holding this program can read a scrambled note;
    the mode exists to stop people who merely intercept the text, so there is
    nothing to keep secret here. }
  SetLength(Result, Size);
  if Size <= 0 then
    Exit;
  FillChar(Result[0], Length(Result), 0);
  N := Length(EanScrambleKey);
  for I := 0 to Size - 1 do
    Result[I] := Ord(EanScrambleKey[(I mod N) + 1]);
end;

function EanBuildNote(const Plain: TBytes; const Passphrase: string;
  Iterations: Integer; const Cipher: string): string;
var
  Env: TEanEnvelope;
  Key: TBytes;
  HeaderBytes: TBytes;
  Body: string;
  Scrambled: Boolean;
  KeyBytes: Integer;
begin
  if not EanCipherIsKnown(Cipher) then
    raise EEanCrypto.Create('Unknown cipher: ' + Cipher);
  if not EanCipherAvailable(Cipher) then
    raise EEanCrypto.Create('This machine has no provider for ' + Cipher);

  Scrambled := Passphrase = '';
  if (not Scrambled) and ((Iterations < EanMinIterations) or
     (Iterations > EanMaxIterations)) then
    raise EEanCrypto.CreateFmt('Iteration count %d is outside %d..%d',
      [Iterations, EanMinIterations, EanMaxIterations]);
  KeyBytes := EanCipherKeyBytes(Cipher);
  Env.Salt := EanRandom(EanSaltBytes);
  Env.Nonce := EanRandom(EanCipherNonceBytes(Cipher));
  Env.Cipher := LowerCase(Cipher);

  if Scrambled then
  begin
    Env.Kdf := EanKdfNone;
    Env.Iterations := 0;
    Env.KeyBits := 0;
    Env.Header := CanonicalHeader(EanFormatVersion, Cipher, EanKdfNone, 0, 0);
    Key := EanScrambleKeyBytes(KeyBytes);
  end
  else
  begin
    Env.Kdf := EanKdfName;
    Env.Iterations := Iterations;
    Env.KeyBits := KeyBytes * 8;
    Env.Header := CanonicalHeader(EanFormatVersion, Cipher, EanKdfName,
      Iterations, Env.KeyBits);
    Key := EanDeriveKey(Passphrase, Env.Salt, Iterations, KeyBytes);
  end;

  HeaderBytes := TEncoding.ASCII.GetBytes(Env.Header);
  try
    Env.Sealed := EanSealWith(Cipher, Plain, Key, Env.Nonce, HeaderBytes);
  finally
    EanWipe(Key);
  end;

  Body := EanB64Encode(Env.Sealed, EanBodyWrap);

  Result := EanStartBanner + sLineBreak +
            Env.Header + sLineBreak +
            'salt=' + EanB64Encode(Env.Salt) + ' nonce=' + EanB64Encode(Env.Nonce) + sLineBreak +
            Body + sLineBreak +
            EanEndBanner + sLineBreak;
end;

function EanOpenNote(const Text, Passphrase: string; out Plain: TBytes;
  out Status: TEanOpenStatus; out Detail: string): Boolean;
var
  Env: TEanEnvelope;
  Key, HeaderBytes: TBytes;
begin
  Plain := nil;
  Result := EanParseNote(Text, Env, Status, Detail);
  if not Result then
    Exit;
  HeaderBytes := TEncoding.ASCII.GetBytes(Env.Header);
  if SameText(Env.Kdf, EanKdfNone) then
    Key := EanScrambleKeyBytes(EanCipherKeyBytes(Env.Cipher))  { no phrase involved }
  else
    Key := EanDeriveKey(Passphrase, Env.Salt, Env.Iterations, Env.KeyBits div 8);
  try
    try
      Plain := EanOpenWith(Env.Cipher, Env.Sealed, Key, Env.Nonce, HeaderBytes);
      Status := osOk;
      Result := True;
    except
      on E: EEanAuth do
      begin
        Status := osWrongPhrase;
        Detail := E.Message;
        Result := False;
      end;
      on E: EEanCrypto do
      begin
        Status := osDamaged;
        Detail := E.Message;
        Result := False;
      end;
    end;
  finally
    EanWipe(Key);
  end;
end;

function EanStatusText(Status: TEanOpenStatus): string;
begin
  case Status of
    osOk: Result := '';
    osNotANote: Result := 'The header and footer lines are not present.  This text does not appear to be encrypted.';
    osBadHeader: Result := 'The header line is not valid.  Unable to decrypt this text.';
    osNewer: Result := 'This note was written by a newer version of Encrypt-A-Note.  Upgrade to read it.';
    osDamaged: Result := 'The note is damaged and could not be read.';
    osWrongPhrase: Result := 'The phrase is wrong, or the note has been altered.';
    osBadParams: Result := 'The note header describes parameters this version cannot use.';
  else
    Result := 'The note could not be read.';
  end;
end;

end.

