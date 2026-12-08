program EncryptANote;

uses
  System.SysUtils,
  System.Classes,
  Vcl.Forms,
  MainForm in 'MainForm.pas' {frmMain},
  PasswordForm in 'PasswordForm.pas' {frmPassword},
  PropertiesForm in 'PropertiesForm.pas' {frmProperties},
  AboutForm in 'AboutForm.pas' {frmAbout},
  HelpForm in 'HelpForm.pas' {frmHelp},
  RegisterForm in 'RegisterForm.pas' {frmRegister},
  Ean.AppInfo in 'Ean.AppInfo.pas',
  Ean.Settings in 'Ean.Settings.pas',
  Ean.Base64 in 'Ean.Base64.pas',
  Ean.BCrypt in 'Ean.BCrypt.pas',
  Ean.Crypto in 'Ean.Crypto.pas',
  Ean.Envelope in 'Ean.Envelope.pas',
  Ean.Registration in 'Ean.Registration.pas';

{$R 'EncryptANote.res'}

var
  FatalLog: string;

procedure LogFatal(E: Exception);
var
  L: TStringList;
begin
  try
    L := TStringList.Create;
    try
      L.Add(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + '  ' + E.ClassName + ': ' + E.Message);
      L.Add('');
      L.Add(E.StackTrace);
      L.SaveToFile(FatalLog);
    finally
      L.Free;
    end;
  except
    { nothing left to do }
  end;
end;

begin
  FatalLog := ChangeFileExt(ParamStr(0), '.crash.log');
  try
    Application.Initialize;
    Application.MainFormOnTaskbar := True;
    Application.Title := 'Encrypt-A-Note';
    Application.CreateForm(TfrmMain, frmMain);
    Application.Run;
  except
    on E: Exception do
      LogFatal(E);
  end;
end.
