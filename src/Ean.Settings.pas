/// <summary>
///   Settings persistence: a plain INI beside the executable, in the spirit of
///   the original COT.INI.  No registry, no user profile, portable by default.
/// </summary>
unit Ean.Settings;

interface

uses
  System.SysUtils,
  System.IniFiles,
  Vcl.Graphics;

type
  TEanSettingsData = record
    FontName: string;
    FontSize: Integer;
    FontColor: TColor;
    FontBold: Boolean;
    FontItalic: Boolean;
    WordWrap: Boolean;
    BackColor: TColor;
    WindowWidth: Integer;
    WindowHeight: Integer;
    Cipher: string;
    RegisteredName: string;
  end;

  TEanSettings = class
  private
    FPath: string;
  public
    constructor Create(const APath: string);
    function Load: TEanSettingsData;
    procedure Save(const Data: TEanSettingsData);
    property Path: string read FPath;
    class function Defaults: TEanSettingsData; static;
    class function DefaultPath: string; static;
  end;

implementation

class function TEanSettings.Defaults: TEanSettingsData;
begin
  Result.FontName := 'Consolas';
  Result.FontSize := 10;
  Result.FontColor := clWindowText;
  Result.FontBold := False;
  Result.FontItalic := False;
  Result.WordWrap := True;
  Result.BackColor := clWindow;
  Result.WindowWidth := 736;
  Result.WindowHeight := 519;
  Result.Cipher := 'aes-256-gcm';
  Result.RegisteredName := '';
end;

class function TEanSettings.DefaultPath: string;
begin
  Result := ChangeFileExt(ParamStr(0), '.ini');
end;

constructor TEanSettings.Create(const APath: string);
begin
  inherited Create;
  FPath := APath;
end;

function TEanSettings.Load: TEanSettingsData;
var
  Ini: TIniFile;
begin
  Result := Defaults;
  if not FileExists(FPath) then
    Exit;
  Ini := TIniFile.Create(FPath);
  try
    Result.FontName := Ini.ReadString('Editor', 'FontName', Result.FontName);
    Result.FontSize := Ini.ReadInteger('Editor', 'FontSize', Result.FontSize);
    Result.FontColor := TColor(Ini.ReadInteger('Editor', 'FontColor', Integer(Result.FontColor)));
    Result.FontBold := Ini.ReadBool('Editor', 'FontBold', Result.FontBold);
    Result.FontItalic := Ini.ReadBool('Editor', 'FontItalic', Result.FontItalic);
    Result.WordWrap := Ini.ReadBool('Editor', 'WordWrap', Result.WordWrap);
    Result.BackColor := TColor(Ini.ReadInteger('Editor', 'BackColor', Integer(Result.BackColor)));
    Result.WindowWidth := Ini.ReadInteger('Window', 'Width', Result.WindowWidth);
    Result.WindowHeight := Ini.ReadInteger('Window', 'Height', Result.WindowHeight);
    Result.Cipher := Ini.ReadString('Crypto', 'Cipher', Result.Cipher);
    Result.RegisteredName := Ini.ReadString('Registration', 'Name', Result.RegisteredName);
  finally
    Ini.Free;
  end;
  if Result.FontSize < 6 then
    Result.FontSize := 10;
  if Result.WindowWidth < 736 then
    Result.WindowWidth := 736;
  if Result.WindowHeight < 380 then
    Result.WindowHeight := 519;
end;

procedure TEanSettings.Save(const Data: TEanSettingsData);
var
  Ini: TIniFile;
begin
  Ini := TIniFile.Create(FPath);
  try
    Ini.WriteString('Editor', 'FontName', Data.FontName);
    Ini.WriteInteger('Editor', 'FontSize', Data.FontSize);
    Ini.WriteInteger('Editor', 'FontColor', Integer(Data.FontColor));
    Ini.WriteBool('Editor', 'FontBold', Data.FontBold);
    Ini.WriteBool('Editor', 'FontItalic', Data.FontItalic);
    Ini.WriteBool('Editor', 'WordWrap', Data.WordWrap);
    Ini.WriteInteger('Editor', 'BackColor', Integer(Data.BackColor));
    Ini.WriteInteger('Window', 'Width', Data.WindowWidth);
    Ini.WriteInteger('Window', 'Height', Data.WindowHeight);
    Ini.WriteString('Crypto', 'Cipher', Data.Cipher);
    Ini.WriteString('Registration', 'Name', Data.RegisteredName);
  finally
    Ini.Free;
  end;
end;

end.
