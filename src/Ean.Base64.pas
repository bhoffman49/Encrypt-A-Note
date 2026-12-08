/// <summary>
///   Base64, written here rather than using System.NetEncoding so that the
///   exact wrap width, padding and error behaviour are ours and testable.
/// </summary>
unit Ean.Base64;

interface

uses
  System.SysUtils;

const
  EanB64Alphabet: array[0..63] of Char =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';

/// <summary> Encodes Data as standard base64. Wrap > 0 breaks lines there. </summary>
function EanB64Encode(const Data: TBytes; Wrap: Integer = 0): string;

/// <summary>
///   Decodes standard base64. Ignores CR/LF/space/tab, accepts missing
///   padding, rejects any other character and impossible lengths.
/// </summary>
function EanB64Decode(const S: string; out Data: TBytes): Boolean;

implementation

function EanB64Encode(const Data: TBytes; Wrap: Integer): string;
var
  I, N, OutLen, P: Integer;
  Buf: TBytes;
  C1, C2, C3: Byte;
begin
  N := Length(Data);
  OutLen := ((N + 2) div 3) * 4;
  SetLength(Buf, OutLen);
  P := 0;
  I := 0;
  while I < N do
  begin
    C1 := Data[I];
    if I + 1 < N then C2 := Data[I + 1] else C2 := 0;
    if I + 2 < N then C3 := Data[I + 2] else C3 := 0;
    Buf[P + 0] := Ord(EanB64Alphabet[C1 shr 2]);
    Buf[P + 1] := Ord(EanB64Alphabet[((C1 and $03) shl 4) or (C2 shr 4)]);
    if I + 1 < N then
      Buf[P + 2] := Ord(EanB64Alphabet[((C2 and $0F) shl 2) or (C3 shr 6)])
    else
      Buf[P + 2] := Ord('=');
    if I + 2 < N then
      Buf[P + 3] := Ord(EanB64Alphabet[C3 and $3F])
    else
      Buf[P + 3] := Ord('=');
    Inc(P, 4);
    Inc(I, 3);
  end;
  if Wrap <= 0 then
    Result := TEncoding.ASCII.GetString(Buf)
  else
  begin
    Result := '';
    I := 0;
    while I < OutLen do
    begin
      if I > 0 then
        Result := Result + sLineBreak;
      if Wrap < OutLen - I then
        Result := Result + TEncoding.ASCII.GetString(Buf, I, Wrap)
      else
        Result := Result + TEncoding.ASCII.GetString(Buf, I, OutLen - I);
      Inc(I, Wrap);
    end;
  end;
end;

function EanB64Value(Ch: Char): Integer;
begin
  case Ch of
    'A'..'Z': Result := Ord(Ch) - Ord('A');
    'a'..'z': Result := Ord(Ch) - Ord('a') + 26;
    '0'..'9': Result := Ord(Ch) - Ord('0') + 52;
    '+': Result := 62;
    '/': Result := 63;
  else
    Result := -1;
  end;
end;

function EanB64Decode(const S: string; out Data: TBytes): Boolean;
var
  Clean: string;
  I, N, Pad, OutLen: Integer;
  V1, V2, V3, V4: Integer;
  B1, B2, B3: Byte;
begin
  SetLength(Data, 0);
  Clean := '';
  SetLength(Clean, Length(S));
  N := 0;
  for I := 1 to Length(S) do
    case S[I] of
      ' ', #9, #10, #13: ;
    else
      begin
        Clean[N + 1] := S[I];
        Inc(N);
      end;
    end;
  SetLength(Clean, N);
  if N = 0 then
    Exit(True);          { empty in, empty out }

  { '=' is only legal as trailing padding. }
  Pad := 0;
  while (N - Pad > 0) and (Clean[N - Pad] = '=') do
    Inc(Pad);
  if Pad > 2 then
    Exit(False);
  for I := 1 to N - Pad do
    if Clean[I] = '=' then
      Exit(False);
  if (N - Pad) mod 4 = 1 then
    Exit(False);
  { Missing padding counts as padding too, so the output length is right. }
  while Length(Clean) mod 4 <> 0 do
  begin
    Clean := Clean + '=';
    Inc(Pad);
  end;

  N := Length(Clean);
  OutLen := (N div 4) * 3 - Pad;
  SetLength(Data, OutLen);
  I := 1;
  OutLen := 0;
  while I <= N do
  begin
    V1 := EanB64Value(Clean[I]);
    V2 := EanB64Value(Clean[I + 1]);
    if (Clean[I + 2] = '=') then V3 := 0 else V3 := EanB64Value(Clean[I + 2]);
    if (Clean[I + 3] = '=') then V4 := 0 else V4 := EanB64Value(Clean[I + 3]);
    if (V1 < 0) or (V2 < 0) or (V3 < 0) or (V4 < 0) then
      Exit(False);
    B1 := Byte((V1 shl 2) or (V2 shr 4));
    B2 := Byte(((V2 and $0F) shl 4) or (V3 shr 2));
    B3 := Byte(((V3 and $03) shl 6) or V4);
    if OutLen < Length(Data) then begin Data[OutLen] := B1; Inc(OutLen); end;
    if OutLen < Length(Data) then begin Data[OutLen] := B2; Inc(OutLen); end;
    if OutLen < Length(Data) then begin Data[OutLen] := B3; Inc(OutLen); end;
    Inc(I, 4);
  end;
  Result := True;
end;

end.
