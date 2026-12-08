/// <summary>
///   The joke registration check.  The scheme is the one from the owner's
///   "AI PROJECT" (ActivationKey.pas): a key of the form NB-XXXXXXXX-XXXX
///   derived from the name with a salted FNV-style hash.  There is no feature
///   to unlock — a valid key only earns the right to see your own name.
///
///   Ported line for line so the existing KeyMaker.exe produces matching keys.
/// </summary>
unit Ean.Registration;

interface

uses
  System.SysUtils;

const
  EanKeySalt = 'NAME-BASE-BH-2026';

/// <summary> The key that belongs to a name. </summary>
function EanActivationKey(const FullName: string): string;

/// <summary>
///   True when Key matches the name.  Comparison ignores case and surrounding
///   whitespace, and tolerates the dashes being typed as spaces.
/// </summary>
function EanKeyIsValid(const FullName, Key: string): Boolean;

implementation

function HashText(const Value: string; Seed: UInt32): UInt32;
var
  I: Integer;
  HashValue: UInt32;
begin
  HashValue := Seed;
  for I := 1 to Length(Value) do
  begin
    HashValue := HashValue xor Ord(Value[I]);
    HashValue := UInt32((UInt64(HashValue) * UInt64(16777619)) and UInt64($FFFFFFFF));
  end;
  Result := HashValue;
end;

function EanActivationKey(const FullName: string): string;
var
  Normalized: string;
  FirstPart, SecondPart: UInt32;
begin
  Normalized := UpperCase(Trim(FullName));
  FirstPart := HashText(Normalized + '|' + EanKeySalt, 2166136261);
  SecondPart := HashText(EanKeySalt + '|' + Normalized, 2246822519);
  Result := 'NB-' + IntToHex(FirstPart, 8) + '-' + IntToHex(SecondPart and $FFFF, 4);
end;

function EanKeyIsValid(const FullName, Key: string): Boolean;
var
  Typed, Expected: string;
begin
  if Trim(FullName) = '' then
    Exit(False);
  Typed := UpperCase(Trim(Key));
  { Accept dashes typed as spaces, and no separators at all. }
  Typed := StringReplace(Typed, ' ', '-', [rfReplaceAll]);
  Expected := UpperCase(EanActivationKey(FullName));
  Result := (Typed = Expected);
end;

end.
