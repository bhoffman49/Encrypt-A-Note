program EanTest;
{ Headless checks for the crypto, suite and envelope units.
  Run: EanTest.exe }

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  System.Classes,
  System.Diagnostics,
  System.IOUtils,
  Ean.BCrypt,
  Ean.Base64,
  Ean.Crypto,
  Ean.Suites,
  Ean.Envelope,
  Ean.Registration;

var
  Failures: Integer;

procedure Check(const Name: string; OK: Boolean; const Detail: string = '');
begin
  if OK then
    Writeln('  ok   ', Name)
  else
  begin
    Writeln('  FAIL ', Name, '  ', Detail);
    Inc(Failures);
  end;
end;

function Utf8(const S: string): TBytes;
begin
  Result := TEncoding.UTF8.GetBytes(S);
end;

function TextOf(const B: TBytes): string;
begin
  Result := TEncoding.UTF8.GetString(B);
end;

function FlipChar(const S: string; Index: Integer): string;
const
  Alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
var
  C: Char;
  P: Integer;
begin
  Result := S;
  C := S[Index];
  P := Pos(C, Alphabet);
  if P = 0 then
    P := 1;
  P := (P mod 64) + 1;
  Result[Index] := Alphabet[P];
end;

/// Flips one character in the middle of the first body line.
function TamperBody(const Note: string): string;
var
  L: TArray<string>;
  BodyLine: Integer;
begin
  L := Note.Split([sLineBreak]);
  BodyLine := 3;
  L[BodyLine] := FlipChar(L[BodyLine], (Length(L[BodyLine]) div 2) + 1);
  Result := String.Join(sLineBreak, L);
end;

procedure TestStructure;
begin
  Writeln('structure');
  Check('AUTHENTICATED_CIPHER_MODE_INFO is 64 bytes',
    SizeOf(BCRYPT_AUTHENTICATED_CIPHER_MODE_INFO) = 64,
    IntToStr(SizeOf(BCRYPT_AUTHENTICATED_CIPHER_MODE_INFO)));
  Check('start banner is 70 columns', Length(EanStartBanner) = EanBannerWidth);
  Check('end banner is 70 columns', Length(EanEndBanner) = EanBannerWidth);
  Check('start banner names the product once', Pos(EanName, EanStartBanner) > 0);
  Check('banners differ', EanStartBanner <> EanEndBanner);
end;

procedure TestBase64;
var
  I, N: Integer;
  Data, Back: TBytes;
  S: string;
begin
  Writeln('base64');
  for N := 0 to 5 do
  begin
    SetLength(Data, N);
    for I := 0 to N - 1 do
      Data[I] := Byte(I * 37 + 5);
    S := EanB64Encode(Data);
    Check(Format('round trip %d bytes', [N]), EanB64Decode(S, Back) and
      (Length(Back) = N));
  end;
  SetLength(Data, 100);
  for I := 0 to 99 do
    Data[I] := Byte(Random(256));
  S := EanB64Encode(Data, 64);
  Check('wrapped encode has line breaks', Pos(sLineBreak, S) > 0);
  Check('wrapped decode round trip', EanB64Decode(S, Back) and
    CompareMem(@Back[0], @Data[0], 100));
  Check('bad character rejected', not EanB64Decode('AAA$', Back));
  Check('missing padding accepted', EanB64Decode('TWFu', Back) and
    (TextOf(Back) = 'Man'));
  Check('single character rejected', not EanB64Decode('A', Back));
  Check('unpadded 1 byte has length 1', EanB64Decode('QQ', Back) and (Length(Back) = 1));
  Check('unpadded 2 bytes has length 2', EanB64Decode('QUI', Back) and (Length(Back) = 2));
  Check('one pad char, 2 bytes', EanB64Decode('QUI=', Back) and (Length(Back) = 2));
  Check('mid-string padding rejected', not EanB64Decode('QQ==QQ==', Back));
  Check('three pad chars rejected', not EanB64Decode('Q===', Back));
end;

procedure TestSuites;
var
  Ids: TArray<string>;
  I: Integer;
  Id, Note, Header: string;
  Plain, Back: TBytes;
  Status: TEanOpenStatus;
  Detail: string;
begin
  Writeln('cipher suites');
  Ids := EanCipherIds;
  Check('three ciphers are catalogued', Length(Ids) = 3, IntToStr(Length(Ids)));
  for I := 0 to High(Ids) do
    Writeln(Format('       %-22s available=%s key=%d nonce=%d tag=%d',
      [EanCipherDisplayName(Ids[I]), BoolToStr(EanCipherAvailable(Ids[I]), True),
       EanCipherKeyBytes(Ids[I]), EanCipherNonceBytes(Ids[I]),
       EanCipherTagBytes(Ids[I])]));

  Check('AES-GCM is always available', EanCipherAvailable(EanCipherAesGcm));
  Check('CBC+HMAC is always available', EanCipherAvailable(EanCipherAesCbcHmac));

  for I := 0 to High(Ids) do
  begin
    Id := Ids[I];
    if not EanCipherAvailable(Id) then
    begin
      Writeln('  skip ', Id, ' (no provider on this machine)');
      Continue;
    end;
    Plain := Utf8('suite round trip: ' + Id + ' â€” Ã¼nÃ¯code');
    Note := EanBuildNote(Plain, 'suite phrase', 100000, Id);
    Header := 'EAN/2/' + Id + '/pbkdf2-sha256/100000/' +
      IntToStr(EanCipherKeyBytes(Id) * 8);
    Check(Format('%s: header names the cipher', [Id]), Pos(Header, Note) > 0,
      Copy(Note, Pos('EAN/2', Note), 60));
    Check(Format('%s: round trip', [Id]),
      EanOpenNote(Note, 'suite phrase', Back, Status, Detail) and
      (TextOf(Back) = TextOf(Plain)),
      EanStatusText(Status) + ' ' + Detail);
    Check(Format('%s: wrong phrase rejected', [Id]),
      not EanOpenNote(Note, 'wrong', Back, Status, Detail) and
      (Status = osWrongPhrase));
    Check(Format('%s: tampered body rejected', [Id]),
      not EanOpenNote(TamperBody(Note), 'suite phrase', Back, Status, Detail));
    Check(Format('%s: flavour is encrypted', [Id]),
      EanFlavourOf(Note) = efEncrypted);
  end;
end;

procedure TestRoundTrip;
var
  Plain, Back: TBytes;
  Note: string;
  Status: TEanOpenStatus;
  Detail: string;
  SW: TStopwatch;
  Big: TBytes;
  I: Integer;
begin
  Writeln('round trip');
  Plain := Utf8('Hello, world.' + sLineBreak + 'Line two.');
  Note := EanBuildNote(Plain, 'correct horse battery staple', 100000);
  Check('envelope starts with the start banner', Pos(EanStartBanner, Note) = 1);
  Check('envelope names the default cipher',
    Pos('EAN/2/aes-256-gcm/pbkdf2-sha256/100000/256', Note) > 0);
  Check('envelope looks like a note', EanLooksLikeNote(Note));
  Check('plain text does not look like a note', not EanLooksLikeNote('Hello'));

  Check('opens with the right phrase',
    EanOpenNote(Note, 'correct horse battery staple', Back, Status, Detail),
    EanStatusText(Status) + ' ' + Detail);
  Check('plaintext survives', TextOf(Back) = TextOf(Plain));

  Check('wrong phrase is rejected',
    not EanOpenNote(Note, 'wrong phrase', Back, Status, Detail));
  Check('wrong phrase maps to osWrongPhrase', Status = osWrongPhrase);

  Plain := Utf8('ZÃ¼rich â€” æ—¥æœ¬èªž â€” ðŸŽ‰'#13#10'second line');
  Note := EanBuildNote(Plain, 'pÃ¤sswÃ¶rd', 100000);
  Check('utf-8 round trip',
    EanOpenNote(Note, 'pÃ¤sswÃ¶rd', Back, Status, Detail) and
    (TextOf(Back) = TextOf(Plain)));

  SetLength(Big, 1024 * 1024);
  for I := 0 to High(Big) do
    Big[I] := Byte((I * 7 + 13) and $FF);
  Note := EanBuildNote(Big, 'big', 100000);
  Check('1 MB round trip',
    EanOpenNote(Note, 'big', Back, Status, Detail) and
    (Length(Back) = Length(Big)) and CompareMem(@Back[0], @Big[0], Length(Big)));

  SW := TStopwatch.StartNew;
  Plain := Utf8('timing');
  Note := EanBuildNote(Plain, 'timing', EanDefaultIterations);
  Check('default cost round trips',
    EanOpenNote(Note, 'timing', Back, Status, Detail));
  SW.Stop;
  Writeln(Format('       default cost: %d iterations, %.0f ms per operation',
    [EanDefaultIterations, SW.Elapsed.TotalMilliseconds / 2]));
end;

procedure TestTampering;
var
  Plain, Back: TBytes;
  Note, Tampered: string;
  Status: TEanOpenStatus;
  Detail: string;
  L: TArray<string>;
  I: Integer;
begin
  Writeln('tampering');
  SetLength(Plain, 300);
  for I := 0 to High(Plain) do
    Plain[I] := Byte(Ord('a') + (I mod 26));
  Note := EanBuildNote(Plain, 'phrase', 100000);
  Check('one flipped body character fails',
    not EanOpenNote(TamperBody(Note), 'phrase', Back, Status, Detail));
  Check('flip maps to osWrongPhrase', Status = osWrongPhrase);

  Tampered := StringReplace(Note, '/100000/', '/100001/', []);
  Check('header cost edit fails (AAD)',
    not EanOpenNote(Tampered, 'phrase', Back, Status, Detail));

  L := Note.Split([sLineBreak]);
  Tampered := '';
  for I := 0 to High(L) do
    if I <> High(L) - 2 then
      Tampered := Tampered + L[I] + sLineBreak;
  Check('missing body line fails',
    not EanOpenNote(Tampered, 'phrase', Back, Status, Detail));

  Tampered := StringReplace(Note, EanEndBanner, '', []);
  Check('missing end banner is a header error',
    not EanOpenNote(Tampered, 'phrase', Back, Status, Detail) and
    (Status = osBadHeader));

  Tampered := StringReplace(Note, 'EAN/2/', 'EAN/9/', []);
  Check('newer version reported as newer',
    (not EanOpenNote(Tampered, 'phrase', Back, Status, Detail)) and
    (Status = osNewer));

  Tampered := StringReplace(Note, 'aes-256-gcm', 'aes-256-cbc-hmac', []);
  Check('cipher relabel fails',
    not EanOpenNote(Tampered, 'phrase', Back, Status, Detail));
end;

procedure TestScramble;
var
  Plain, Back: TBytes;
  Note, Tampered: string;
  Status: TEanOpenStatus;
  Detail: string;
begin
  Writeln('scramble only');
  Plain := Utf8('no shared phrase is needed for this one');
  Note := EanBuildNote(Plain, '');
  Check('header says none', Pos('EAN/2/aes-256-gcm/none/0/0', Note) > 0,
    Copy(Note, Pos('EAN/2', Note), 40));
  Check('flavour is scrambled', EanFlavourOf(Note) = efScrambled);
  Check('protected note is the other flavour',
    EanFlavourOf(EanBuildNote(Plain, 'x', 100000)) = efEncrypted);
  Check('plain text is plain', EanFlavourOf('hello') = efPlain);

  Check('opens with no phrase',
    EanOpenNote(Note, '', Back, Status, Detail) and (TextOf(Back) = TextOf(Plain)),
    EanStatusText(Status) + ' ' + Detail);
  Check('opens even when a phrase is typed',
    EanOpenNote(Note, 'ignored', Back, Status, Detail) and
    (TextOf(Back) = TextOf(Plain)));

  Tampered := TamperBody(Note);
  Check('scrambled note is still authenticated',
    not EanOpenNote(Tampered, '', Back, Status, Detail));

  Tampered := StringReplace(Note, 'EAN/2/aes-256-gcm/none/0/0',
    'EAN/2/aes-256-gcm/pbkdf2-sha256/600000/256', []);
  Check('relabelled as protected cannot be opened',
    not EanOpenNote(Tampered, '', Back, Status, Detail));

  Check('the same text scrambles differently each time',
    EanBuildNote(Plain, '') <> EanBuildNote(Plain, ''));
end;

procedure TestRegistration;
begin
  Writeln('registration (the joke)');
  Check('Bob key', EanActivationKey('Bob') = 'NB-B7D67DB5-6647',
    EanActivationKey('Bob'));
  Check('Kevin Hoffman key', EanActivationKey('Kevin Hoffman') = 'NB-CF198A80-F75E',
    EanActivationKey('Kevin Hoffman'));
  Check('name is trimmed and upper-cased',
    EanActivationKey('  bob ') = 'NB-B7D67DB5-6647', EanActivationKey('  bob '));
  Check('valid key accepted', EanKeyIsValid('Bob', 'NB-B7D67DB5-6647'));
  Check('key is case-insensitive', EanKeyIsValid('Bob', 'nb-b7d67db5-6647'));
  Check('spaces may replace dashes', EanKeyIsValid('Bob', 'NB B7D67DB5 6647'));
  Check('wrong key rejected', not EanKeyIsValid('Bob', 'NB-00000000-0000'));
  Check('key for another name rejected',
    not EanKeyIsValid('Bob', 'NB-88003EE6-3510'));
  Check('empty name rejected', not EanKeyIsValid('', 'NB-B7D67DB5-6647'));
end;

procedure TestLegacy;
var
  Path: string;
  Text: string;
  Plain: TBytes;
  Status: TEanOpenStatus;
  Detail: string;
begin
  Writeln('version 1 compatibility');
  Path := 'docs\sample-note-v1.txt';
  if not FileExists(Path) then
  begin
    Writeln('  skip (docs\sample-note-v1.txt not found)');
    Exit;
  end;
  Text := TFile.ReadAllText(Path, TEncoding.ASCII);
  Check('v1 note still opens',
    EanOpenNote(Text, 'correct horse battery staple', Plain, Status, Detail),
    EanStatusText(Status) + ' ' + Detail);
  Check('v1 plaintext intact',
    Pos('Hello from the other side.', TextOf(Plain)) > 0);
  Check('v1 note reads as encrypted', EanFlavourOf(Text) = efEncrypted);
end;

function FlavourIsFast: Boolean;
var
  Big: TBytes;
  Note: string;
  T: Int64;
  I: Integer;
begin
  SetLength(Big, 2 * 1024 * 1024);
  for I := 0 to High(Big) do
    Big[I] := Byte(I * 31);
  Note := EanBuildNote(Big, 'p', 100000);
  T := System.Diagnostics.TStopwatch.GetTimeStamp;
  for I := 1 to 20 do
    if EanFlavourOf(Note) <> efEncrypted then
      Exit(False);
  Result := (System.Diagnostics.TStopwatch.GetTimeStamp - T) * 1000 div System.Diagnostics.TStopwatch.Frequency < 500;
end;

function RaisesCrypto(Iter: Integer): Boolean;
begin
  Result := False;
  try
    EanBuildNote(Utf8('x'), 'p', Iter);
  except
    on EEanCrypto do Result := True;
  end;
end;

procedure TestLeniency;
var
  Plain, Back: TBytes;
  Note, LfNote: string;
  Status: TEanOpenStatus;
  Detail: string;
begin
  Writeln('parsing leniency');
  { regression: newer format with a different field count reports 'newer' }
  Note := EanBuildNote(Utf8('x'), 'p', 100000);
  Note := StringReplace(Note, 'EAN/2/aes-256-gcm/pbkdf2-sha256/100000/256',
    'EAN/3/aes-256-gcm/pbkdf2-sha256/100000/256/extra', []);
  Check('newer version with extra field reports osNewer',
    (not EanOpenNote(Note, 'p', Plain, Status, Detail)) and (Status = osNewer));
  { regression: flavour sniffing reads only the head, and copes with CR / LF / CRLF }
  Check('flavour: CR-only note', EanFlavourOf(StringReplace(
    EanBuildNote(Utf8('x'), 'p', 100000), #13#10, #13, [rfReplaceAll])) = efEncrypted);
  Check('flavour: blank lines first', EanFlavourOf(#13#10#13#10 +
    EanBuildNote(Utf8('x'), '')) = efScrambled);
  Check('flavour: plain text', EanFlavourOf('hello'#13#10'world') = efPlain);
  Check('flavour: empty', EanFlavourOf('') = efPlain);
  Check('flavour: 3 MB body is fast', FlavourIsFast);
  { regression: building with an unreadable iteration count must refuse }
  Check('low iteration count refused', RaisesCrypto(1000));
  Plain := Utf8('lenient');
  Note := EanBuildNote(Plain, 'p', 100000);

  LfNote := StringReplace(Note, sLineBreak, #10, [rfReplaceAll]);
  Check('LF-only envelope parses',
    EanOpenNote(LfNote, 'p', Back, Status, Detail) and (TextOf(Back) = 'lenient'));
  Check('surrounding blank lines parse',
    EanOpenNote(sLineBreak + sLineBreak + Note + sLineBreak + sLineBreak,
      'p', Back, Status, Detail));
  Check('extra spaces in banner parse',
    EanOpenNote(StringReplace(Note, ' START ', '  START  ', []),
      'p', Back, Status, Detail));
  Check('empty text is not a note',
    not EanOpenNote('', 'p', Back, Status, Detail) and (Status = osNotANote));
end;

begin
  Randomize;
  Failures := 0;
  Writeln('ENCRYPT-A-NOTE unit tests');
  Writeln;
  TestStructure;
  TestBase64;
  TestSuites;
  TestRoundTrip;
  TestTampering;
  TestScramble;
  TestRegistration;
  TestLegacy;
  TestLeniency;
  Writeln;
  if Failures = 0 then
    Writeln('ALL PASS')
  else
    Writeln(Format('%d FAILURE(S)', [Failures]));
  ExitCode := Failures;
end.
