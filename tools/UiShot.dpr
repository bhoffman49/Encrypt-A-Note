program UiShot;
{ Renders each form to a PNG by bringing it to the front and capturing the
  screen pixels inside its rectangle.  Works from a build shell.
  Usage: UiShot.exe <outdir> }

{$APPTYPE CONSOLE}

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  Vcl.Forms,
  Vcl.Graphics,
  Vcl.Imaging.pngimage,
  MainForm,
  PasswordForm,
  PropertiesForm,
  AboutForm,
  HelpForm;

var
  OutDir: string;

procedure Shot(AForm: TForm; const Name: string);
var
  Bmp: TBitmap;
  Png: TPngImage;
  Path: string;
  R: TRect;
  W, H: Integer;
  ScreenDC: HDC;
begin
  AForm.Show;
  SetWindowPos(AForm.Handle, HWND_TOPMOST, 40, 40, 0, 0,
    SWP_NOSIZE or SWP_SHOWWINDOW);
  BringWindowToTop(AForm.Handle);
  UpdateWindow(AForm.Handle);
  Application.ProcessMessages;
  Sleep(350);
  Application.ProcessMessages;
  UpdateWindow(AForm.Handle);

  GetWindowRect(AForm.Handle, R);
  W := R.Right - R.Left;
  H := R.Bottom - R.Top;
  Bmp := TBitmap.Create;
  try
    Bmp.SetSize(W, H);
    ScreenDC := GetWindowDC(AForm.Handle);
    try
      BitBlt(Bmp.Canvas.Handle, 0, 0, W, H, ScreenDC, 0, 0, SRCCOPY);
    finally
      ReleaseDC(AForm.Handle, ScreenDC);
    end;
    Png := TPngImage.Create;
    try
      Png.Assign(Bmp);
      Path := IncludeTrailingPathDelimiter(OutDir) + Name + '.png';
      Png.SaveToFile(Path);
      Writeln('wrote ', Path, Format(' (%dx%d)', [W, H]));
    finally
      Png.Free;
    end;
  finally
    Bmp.Free;
  end;
  AForm.Hide;
end;

var
  Main: TfrmMain;
  Pw: TfrmPassword;
  Props: TfrmProperties;
  About: TfrmAbout;
  Help: TfrmHelp;
  P: TEanProperties;
begin
  OutDir := ParamStr(1);
  if OutDir = '' then
    OutDir := '.';

  Application.Initialize;
  Application.MainFormOnTaskbar := False;

  Main := TfrmMain.Create(nil);
  try
    Shot(Main, 'ui-startup');
    Main.txtNote.Text :=
      'For Windows 11 system icons, check C:\Windows\SystemResources\ for .mun files ' +
      '(such as shell32.dll.mun or imageres.dll.mun) alongside standard .dll files ' +
      'in C:\Windows\System32\.' + sLineBreak +
      sLineBreak +
      'This line is long on purpose: with word wrap on it should fold, not scroll.' +
      sLineBreak +
      '********************** START  ENCRYPT-A-NOTE **********************';
    Main.txtNote.SelectAll;
    Shot(Main, 'ui-main');
  finally
    Main.Free;
  end;

  Pw := TfrmPassword.Create(nil);
  try
    Pw.Kind := pkEnter;
    Shot(Pw, 'ui-password');
  finally
    Pw.Free;
  end;

  Pw := TfrmPassword.Create(nil);
  try
    Pw.Kind := pkEnter;
    Pw.Show;
    Pw.chkNoPhrase.Checked := True;
    Pw.chkNoPhraseClick(nil);
    Shot(Pw, 'ui-password-scramble');
  finally
    Pw.Free;
  end;

  Props := TfrmProperties.Create(nil);
  try
    P.Size := 1234;
    P.DecryptedSize := -1;
    P.IsNote := True;
    P.FormatInfo := 'EAN/1, authenticated';
    P.KdfInfo := 'PBKDF2-HMAC-SHA256, 600000 iterations, 256-bit key';
    Props.Load(P);
    Shot(Props, 'ui-properties');
  finally
    Props.Free;
  end;

  About := TfrmAbout.Create(nil);
  try
    Shot(About, 'ui-about');
  finally
    About.Free;
  end;

  About := TfrmAbout.Create(nil);
  try
    About.RegisteredName := 'Bob';
    Shot(About, 'ui-about-registered');
  finally
    About.Free;
  end;

  Help := TfrmHelp.Create(nil);
  try
    Shot(Help, 'ui-help');
  finally
    Help.Free;
  end;

  Writeln('done');
end.
