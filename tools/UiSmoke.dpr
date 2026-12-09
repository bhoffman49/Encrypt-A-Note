program UiSmoke;
{ Headless checks of the main form's state machine: byte counts, type label,
  enable rules, selection handling.  No modal dialogs are touched. }

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  Vcl.Forms,
  Vcl.ComCtrls,
  Vcl.Buttons,
  Vcl.Controls,
  Ean.Envelope,
  Ean.Settings,
  MainForm,
  AboutForm,
  PasswordForm,
  RegisterForm,
  HelpForm;

{ True when S carries the three-codepoint mojibake that a UTF-8 em-dash decays
  into when the source file is read as Windows-1252 (missing BOM). }
function HasMojibake(const S: string): Boolean;
begin
  Result := (Pos(#$00E2#$20AC#$201D, S) > 0) or   { em-dash --> a-euro-" }
            (Pos(#$00E2#$20AC#$0153, S) > 0) or   { en-dash }
            (Pos(#$00E2#$20AC#$2122, S) > 0);     { right single quote }
end;

type
  { TNotifyEvent is a method pointer, so the probe has to be an object. }
  TRegisterProbe = class
  public
    Fired: Boolean;
    procedure Handle(Sender: TObject);
  end;

procedure TRegisterProbe.Handle(Sender: TObject);
begin
  Fired := True;
end;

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

function BytesPanel(F: TfrmMain): string;
begin
  Result := F.StatusBar.Panels[0].Text;
end;

function TypePanel(F: TfrmMain): string;
begin
  Result := F.StatusBar.Panels[1].Text;
end;

var
  F: TfrmMain;
  Note: string;
  Key: Word;
  About: TfrmAbout;
  Settings: TEanSettings;
  Data: TEanSettingsData;
  IniPath: string;
  Probe: TRegisterProbe;
  Reg: TfrmRegister;
  Pwd: TfrmPassword;
  Help: TfrmHelp;
  I: Integer;
  AnyMojibake: Boolean;
begin
  Failures := 0;
  Application.Initialize;
  Application.MainFormOnTaskbar := False;

  F := TfrmMain.Create(nil);
  try
    F.Show;
    Application.ProcessMessages;

    Check('empty editor shows 0 bytes', BytesPanel(F) = ' 0 bytes', BytesPanel(F));
    Check('empty editor is Normal Text', TypePanel(F) = ' Normal Text', TypePanel(F));
    Check('commands stay enabled when empty', F.btnSave.Enabled and F.btnEncrypt.Enabled and F.btnCut.Enabled);
    Check('cipher menu lists three ciphers', F.cbCipher.Items.Count = 3,
      IntToStr(F.cbCipher.Items.Count));
    Check('default cipher is AES-GCM',
      Pos('AES-256-GCM', F.cbCipher.Items[F.cbCipher.ItemIndex]) = 1,
      F.cbCipher.Items[F.cbCipher.ItemIndex]);

    F.txtNote.Text := 'hello';
    Application.ProcessMessages;
    Check('5 bytes counted', BytesPanel(F) = ' 5 bytes', BytesPanel(F));
    Check('save enabled with text', F.btnSave.Enabled);
    Check('encrypt enabled with text', F.btnEncrypt.Enabled);

    F.txtNote.SelectAll;
    F.txtNoteMouseUp(F, mbLeft, [], 0, 0);
    Check('selection counted', BytesPanel(F) = ' 5 bytes selected', BytesPanel(F));

    F.txtNote.SelLength := 0;
    F.txtNote.SelStart := 5;
    Key := 0;
    F.txtNoteKeyUp(F, Key, []);
    Check('selection cleared', BytesPanel(F) = ' 5 bytes', BytesPanel(F));

    Note := EanBuildNote(TEncoding.UTF8.GetBytes('secret'), 'phrase', 100000);
    F.txtNote.Text := Note;
    Application.ProcessMessages;
    Check('envelope detected as encrypted',
      TypePanel(F) = ' Encrypted Text', TypePanel(F));

    F.txtNote.Text := EanBuildNote(TEncoding.UTF8.GetBytes('scrambled'), '');
    Application.ProcessMessages;
    Check('scrambled note labelled as scrambled',
      TypePanel(F) = ' Scrambled Text', TypePanel(F));

    F.txtNote.Text := 'plain again';
    Application.ProcessMessages;
    Check('plain text detected again',
      TypePanel(F) = ' Normal Text', TypePanel(F));

    F.txtNote.Text := '';
    Application.ProcessMessages;
    Check('back to empty', (BytesPanel(F) = ' 0 bytes') and
      (TypePanel(F) = ' Normal Text'));

    About := TfrmAbout.Create(nil);
    try
      Check('about starts unregistered',
        (About.lblRegistered.Caption = '') and About.btnRegister.Visible);
      Probe := TRegisterProbe.Create;
      try
        About.OnRegister := Probe.Handle;
        About.btnRegister.Click;
        Check('register button fires the handler', Probe.Fired);
      finally
        Probe.Free;
      end;
      About.RegisteredName := 'Bob';
      Check('about shows the registered name',
        About.lblRegistered.Caption = 'Registered to: Bob', About.lblRegistered.Caption);
      Check('register button hidden once registered', not About.btnRegister.Visible);
      About.RegisteredName := '';
      Check('clearing the name brings the button back', About.btnRegister.Visible);
    finally
      About.Free;
    end;

    IniPath := IncludeTrailingPathDelimiter(GetEnvironmentVariable('TEMP')) +
      'ean-smoke-test.ini';
    Settings := TEanSettings.Create(IniPath);
    try
      Data := TEanSettings.Defaults;
      Data.RegisteredName := 'Kevin Hoffman';
      Data.Cipher := 'chacha20-poly1305';
      Settings.Save(Data);
      Data := Settings.Load;
      Check('settings keep the registered name', Data.RegisteredName = 'Kevin Hoffman',
        Data.RegisteredName);
      Check('settings keep the cipher', Data.Cipher = 'chacha20-poly1305', Data.Cipher);
    finally
      Settings.Free;
      DeleteFile(IniPath);
    end;

    { --- encoding regression: captions must not be Windows-1252 mojibake --- }
    Reg := TfrmRegister.Create(nil);
    try
      Check('register hint has a real em-dash (U+2014)',
        Pos(#$2014, Reg.lblHint.Caption) > 0, Reg.lblHint.Caption);
      Check('register hint is not mojibake',
        not HasMojibake(Reg.lblHint.Caption), Reg.lblHint.Caption);
    finally
      Reg.Free;
    end;

    AnyMojibake := False;
    Help := TfrmHelp.Create(nil);
    try
      for I := 0 to Help.lstTopics.Items.Count - 1 do
      begin
        if HasMojibake(Help.lstTopics.Items[I]) then
          AnyMojibake := True;
        Help.lstTopics.ItemIndex := I;
        Help.lstTopicsClick(Help);
        if HasMojibake(Help.memBody.Text) then
          AnyMojibake := True;
      end;
      Check('help text is free of encoding mojibake', not AnyMojibake);
    finally
      Help.Free;
    end;

    { --- passphrase read-then-wipe order (regression: a clear-on-close hook
          wiped the phrase before AskPhrase could read it, breaking encryption) --- }
    Pwd := TfrmPassword.Create(nil);
    try
      Pwd.edtPhrase.Text := 'correct horse battery staple';
      { AskPhrase reads F.Phrase after ShowModal returns; it must still be there }
      Check('phrase is readable (not wiped early)',
        Pwd.Phrase = 'correct horse battery staple', Pwd.Phrase);
      { no OnClose handler may wipe it before the caller reads it }
      Check('no premature clear-on-close hook', not Assigned(Pwd.OnClose));
      { WipePhrase, called after the read, clears the edit buffer }
      Pwd.WipePhrase;
      Check('WipePhrase clears the field', Pwd.edtPhrase.Text = '',
        '[' + Pwd.edtPhrase.Text + ']');
    finally
      Pwd.Free;
    end;

    Writeln;
    if Failures = 0 then
      Writeln('ALL PASS')
    else
      Writeln(Format('%d FAILURE(S)', [Failures]));
    F.Hide;
  finally
    F.Free;
  end;
  ExitCode := Failures;
end.
