/// <summary>
///   Main window: the editor, its toolbar, menu and status bar, and the
///   encrypt/decrypt commands.  Behaviour follows docs\BEHAVIOUR.md.
/// </summary>
unit MainForm;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes,
  System.UITypes, System.IOUtils,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.Menus,
  Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Buttons, Vcl.ComCtrls, Vcl.Clipbrd,
  Ean.Settings, Ean.Envelope, Ean.Crypto;

type
  TfrmMain = class(TForm)
    MainMenu: TMainMenu;
    mnuAction: TMenuItem;
    mnuNew: TMenuItem;
    mnuOpen: TMenuItem;
    mnuSaveAs: TMenuItem;
    mnuSepA1: TMenuItem;
    mnuEncrypt: TMenuItem;
    mnuDecrypt: TMenuItem;
    mnuSepA2: TMenuItem;
    mnuProperties: TMenuItem;
    mnuSepA3: TMenuItem;
    mnuExit: TMenuItem;
    mnuEdit: TMenuItem;
    mnuUndo: TMenuItem;
    mnuSepE1: TMenuItem;
    mnuCut: TMenuItem;
    mnuCopy: TMenuItem;
    mnuPaste: TMenuItem;
    mnuDelete: TMenuItem;
    mnuSelectAll: TMenuItem;
    mnuOptions: TMenuItem;
    mnuFont: TMenuItem;
    mnuTextColor: TMenuItem;
    mnuBackColor: TMenuItem;
    mnuSepO1: TMenuItem;
    mnuWordWrap: TMenuItem;
    mnuHelp: TMenuItem;
    mnuContents: TMenuItem;
    mnuSepH1: TMenuItem;
    mnuAbout: TMenuItem;
    panToolbar: TPanel;
    sep1: TPanel;
    sep2: TPanel;
    sep3: TPanel;
    btnNew: TSpeedButton;
    btnOpen: TSpeedButton;
    btnSave: TSpeedButton;
    btnCut: TSpeedButton;
    btnCopy: TSpeedButton;
    btnPaste: TSpeedButton;
    btnSelectAll: TSpeedButton;
    btnDelete: TSpeedButton;
    btnUndo: TSpeedButton;
    btnEncrypt: TSpeedButton;
    btnDecrypt: TSpeedButton;
    cbCipher: TComboBox;
    panEditor: TPanel;
    txtNote: TMemo;
    StatusBar: TStatusBar;
    OpenDialog1: TOpenDialog;
    SaveDialog1: TSaveDialog;
    FontDialog1: TFontDialog;
    TextColorDialog: TColorDialog;
    BackColorDialog: TColorDialog;
    UndoTimer: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure txtNoteChange(Sender: TObject);
    procedure txtNoteKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure txtNoteMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure UndoTimerTimer(Sender: TObject);
    procedure mnuNewClick(Sender: TObject);
    procedure mnuOpenClick(Sender: TObject);
    procedure mnuSaveAsClick(Sender: TObject);
    procedure mnuExitClick(Sender: TObject);
    procedure mnuEncryptClick(Sender: TObject);
    procedure mnuDecryptClick(Sender: TObject);
    procedure mnuPropertiesClick(Sender: TObject);
    procedure mnuUndoClick(Sender: TObject);
    procedure mnuCutClick(Sender: TObject);
    procedure mnuCopyClick(Sender: TObject);
    procedure mnuPasteClick(Sender: TObject);
    procedure mnuDeleteClick(Sender: TObject);
    procedure mnuSelectAllClick(Sender: TObject);
    procedure mnuFontClick(Sender: TObject);
    procedure mnuTextColorClick(Sender: TObject);
    procedure mnuBackColorClick(Sender: TObject);
    procedure mnuWordWrapClick(Sender: TObject);
    procedure mnuContentsClick(Sender: TObject);
    procedure mnuAboutClick(Sender: TObject);
    procedure cbCipherChange(Sender: TObject);
  private
    FSettings: TEanSettings;
    FData: TEanSettingsData;
    FUndo: TStringList;
    FBaseText: string;
    FBusy: Boolean;
    FBytesPanel: TStatusPanel;
    FTypePanel: TStatusPanel;
    FCipherIds: TArray<string>;
    { Toolbar icons are loaded once from the embedded PNG resources and kept
      for the life of the form. }
    FIconButtons: TArray<TSpeedButton>;
    FIconNormal: TArray<TBitmap>;
    procedure LoadCipherMenu;
    function SelectedCipher: string;
    procedure SaveSettings;
    procedure ApplyEditorStyle;
    procedure ApplyGlyphs;
    procedure UpdateStatus;
    procedure UpdateUI;
    procedure UpdateAll;
    procedure Snapshot;
    procedure SetNoteText(const S: string);
    function NoteIsEncrypted: Boolean;
    function SelectedBytes: Integer;
    function TextBytes: Integer;
    procedure Warn(const Msg: string);
    procedure DoNew;
    procedure DoOpen;
    procedure DoSaveAs;
    procedure DoEncrypt;
    procedure DoDecrypt;
    procedure DoPaste;
    procedure DoDeleteSelection;
    procedure DoUndo;
    procedure DoProperties;
    procedure DoRegister(Sender: TObject);
    procedure UpdateTitle;
  end;

var
  frmMain: TfrmMain;

implementation

uses
  PasswordForm, PropertiesForm, AboutForm, HelpForm, RegisterForm,
  Ean.AppInfo, Ean.Suites, Ean.Registration,
  Vcl.Imaging.pngimage;

{$R *.dfm}
// Toolbar glyphs and the application icon travel with this unit, so every host
// (the app, UiShot, the tests) gets the same embedded artwork.
{$R 'icons.res'}
{$R 'appicon.res'}

const
  MaxUndo = 32;
  UndoPauseMs = 800;

procedure TfrmMain.Warn(const Msg: string);
begin
  MessageDlg(Msg, mtWarning, [mbOK], 0);
end;

procedure TfrmMain.FormCreate(Sender: TObject);
begin
  FSettings := TEanSettings.Create(TEanSettings.DefaultPath);
  FData := FSettings.Load;
  FUndo := TStringList.Create;
  FBaseText := '';
  FBusy := False;
  UpdateTitle;

  FBytesPanel := StatusBar.Panels.Add;
  FBytesPanel.Width := MulDiv(260, Screen.PixelsPerInch, 96);
  FBytesPanel.Alignment := taLeftJustify;
  FTypePanel := StatusBar.Panels.Add;
  FTypePanel.Width := MulDiv(180, Screen.PixelsPerInch, 96);
  FTypePanel.Alignment := taLeftJustify;
  StatusBar.Panels.Add;                    { spring filler }

  UndoTimer.Interval := UndoPauseMs;

  { The toolbar is sized for 736 px at 96 DPI; the buttons scale with the
    monitor, so the floor that prevents clipping has to scale with it too. }
  Constraints.MinWidth := MulDiv(736, Screen.PixelsPerInch, 96);
  Constraints.MinHeight := MulDiv(380, Screen.PixelsPerInch, 96);
  Width := FData.WindowWidth;
  Height := FData.WindowHeight;

  ApplyEditorStyle;
  ApplyGlyphs;
  LoadCipherMenu;
  UpdateAll;
  ActiveControl := txtNote;
end;

procedure TfrmMain.LoadCipherMenu;
var
  Ids: TArray<string>;
  I, Picked: Integer;
begin
  FCipherIds := nil;
  cbCipher.Items.BeginUpdate;
  try
    cbCipher.Items.Clear;
    Ids := EanCipherIds;
    for I := 0 to High(Ids) do
      if EanCipherAvailable(Ids[I]) then
      begin
        cbCipher.Items.AddObject(EanCipherDisplayName(Ids[I]),
          TObject(Length(FCipherIds)));
        SetLength(FCipherIds, Length(FCipherIds) + 1);
        FCipherIds[High(FCipherIds)] := Ids[I];
      end;
  finally
    cbCipher.Items.EndUpdate;
  end;

  Picked := 0;
  for I := 0 to High(FCipherIds) do
    if SameText(FCipherIds[I], FData.Cipher) then
    begin
      Picked := I;
      Break;
    end;
  if cbCipher.Items.Count > 0 then
  begin
    cbCipher.ItemIndex := Picked;
    FData.Cipher := FCipherIds[Picked];
  end;
  cbCipher.Hint := 'Cipher used when encrypting.  Decrypting reads the cipher ' +
    'from the note, so any of these opens any note.';
end;

function TfrmMain.SelectedCipher: string;
begin
  if (cbCipher.ItemIndex >= 0) and (cbCipher.ItemIndex <= High(FCipherIds)) then
    Result := FCipherIds[cbCipher.ItemIndex]
  else
    Result := EanCipherAesGcm;
end;

procedure TfrmMain.cbCipherChange(Sender: TObject);
begin
  if cbCipher.ItemIndex < 0 then
    Exit;
  FData.Cipher := SelectedCipher;
  SaveSettings;
end;

procedure TfrmMain.FormDestroy(Sender: TObject);
var
  I: Integer;
begin
  for I := 0 to High(FIconNormal) do
    FIconNormal[I].Free;
  FUndo.Free;
  FSettings.Free;
end;

procedure TfrmMain.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  SaveSettings;
  CanClose := True;
end;

procedure TfrmMain.SaveSettings;
begin
  if WindowState = wsNormal then
  begin
    FData.WindowWidth := Width;
    FData.WindowHeight := Height;
  end;
  try
    FSettings.Save(FData);
  except
    { A read-only folder must not stop the program from closing. }
  end;
end;

procedure TfrmMain.ApplyEditorStyle;
var
  Style: TFontStyles;
begin
  Style := [];
  if FData.FontBold then
    Include(Style, fsBold);
  if FData.FontItalic then
    Include(Style, fsItalic);

  txtNote.Font.Name := FData.FontName;
  txtNote.Font.Size := FData.FontSize;
  txtNote.Font.Style := Style;
  txtNote.Font.Color := FData.FontColor;
  txtNote.Color := FData.BackColor;

  txtNote.WordWrap := FData.WordWrap;
  if FData.WordWrap then
    txtNote.ScrollBars := ssVertical
  else
    txtNote.ScrollBars := ssBoth;

  mnuWordWrap.Checked := FData.WordWrap;
end;

{ Loads one PNG from the embedded EANICON_* resources and composites it onto
  the button face colour, which TSpeedButton treats as the transparent colour
  (it reads the glyph's bottom-left pixel).  Keeps the EXE self-contained. }
function LoadIconBitmap(const ResName: string; Pixels: Integer): TBitmap;
var
  RS: TResourceStream;
  Png: TPngImage;
begin
  Result := TBitmap.Create;
  try
    Result.PixelFormat := pf24bit;
    Result.SetSize(Pixels, Pixels);
    Result.Canvas.Brush.Color := clBtnFace;
    Result.Canvas.FillRect(Rect(0, 0, Pixels, Pixels));
    RS := TResourceStream.Create(HInstance, ResName, RT_RCDATA);
    try
      Png := TPngImage.Create;
      try
        Png.LoadFromStream(RS);
        SetStretchBltMode(Result.Canvas.Handle, HALFTONE);
        SetBrushOrgEx(Result.Canvas.Handle, 0, 0, nil);
        Result.Canvas.StretchDraw(Rect(0, 0, Pixels, Pixels), Png);
      finally
        Png.Free;
      end;
    finally
      RS.Free;
    end;
    { Guarantee the transparent corner even if the art reaches it. }
    Result.Canvas.Pixels[0, Pixels - 1] := clBtnFace;
  except
    Result.Free;
    raise;
  end;
end;

procedure TfrmMain.ApplyGlyphs;
const
  IconRes: array[0..10] of string = (
    'EANICON_NEW', 'EANICON_OPEN', 'EANICON_SAVE', 'EANICON_CUT',
    'EANICON_COPY', 'EANICON_PASTE', '', 'EANICON_DELETE',
    'EANICON_UNDO', 'EANICON_ENCRYPT', 'EANICON_DECRYPT');
  IconHint: array[0..10] of string = (
    'New (Ctrl+N)', 'Open file (Ctrl+O)', 'Save file as (Ctrl+S)',
    'Cut (Ctrl+X)', 'Copy (Ctrl+C)', 'Paste (Ctrl+V)', 'Select all',
    'Delete selection (Ctrl+Del)', 'Undo (Ctrl+Z)', 'Encrypt (Ctrl+E)',
    'Decrypt (Ctrl+D)');
  IconCaption: array[0..10] of string = (
    '', '', '', '', '', '', 'All', '', '', 'Encrypt', 'Decrypt');
var
  I, Px: Integer;
  Res: string;
  Env: string;
begin
  FIconButtons := TArray<TSpeedButton>.Create(btnNew, btnOpen, btnSave,
    btnCut, btnCopy, btnPaste, btnSelectAll, btnDelete, btnUndo,
    btnEncrypt, btnDecrypt);
  SetLength(FIconNormal, Length(FIconButtons));

  { Toolbar icons are 16 px at 96 DPI and scale with the monitor.  Above 120 DPI
    the 32 px resource is used so the glyph stays sharp.  EAN_ICON_PIXELS is a
    test hook (lets a render pass exercise the large path on a 96 DPI screen). }
  Px := MulDiv(16, Screen.PixelsPerInch, 96);
  Env := GetEnvironmentVariable('EAN_ICON_PIXELS');
  if Env <> '' then
    Px := StrToIntDef(Env, Px);
  if Px < 12 then
    Px := 12;

  for I := 0 to High(FIconButtons) do
  begin
    with FIconButtons[I] do
    begin
      Font.Style := [];
      Font.Name := 'Segoe UI';
      Font.Size := 9;
      Hint := IconHint[I];
      Caption := IconCaption[I];
      Layout := blGlyphLeft;
      Spacing := 5;
      Margin := 4;
    end;
    if IconRes[I] = '' then
    begin
      { Select All keeps the original's word; no bitmap. }
      FIconButtons[I].Font.Size := 8;
      Continue;
    end;
    Res := IconRes[I];
    if Px > 20 then
      Res := Res + '_2X';
    FIconNormal[I] := LoadIconBitmap(Res, Px);
    FIconButtons[I].Glyph.Assign(FIconNormal[I]);
    FIconButtons[I].NumGlyphs := 1;
  end;
end;

function TfrmMain.NoteIsEncrypted: Boolean;
begin
  Result := EanFlavourOf(txtNote.Text) <> efPlain;
end;

function TfrmMain.TextBytes: Integer;
begin
  Result := TEncoding.UTF8.GetByteCount(txtNote.Text);
end;

function TfrmMain.SelectedBytes: Integer;
begin
  if txtNote.SelLength <= 0 then
    Result := 0
  else
    Result := TEncoding.UTF8.GetByteCount(txtNote.SelText);
end;

procedure TfrmMain.UpdateStatus;
var
  Txt: string;
  Bytes: Integer;
begin
  Txt := txtNote.Text;                 { one copy of the text per update }
  if txtNote.SelLength > 0 then
    FBytesPanel.Text := Format(' %d bytes selected', [SelectedBytes])
  else
  begin
    Bytes := TEncoding.UTF8.GetByteCount(Txt);
    if Bytes = 1 then
      FBytesPanel.Text := ' 1 byte'
    else
      FBytesPanel.Text := Format(' %d bytes', [Bytes]);
  end;

  case EanFlavourOf(Txt) of
    efScrambled: FTypePanel.Text := ' Scrambled Text';
    efEncrypted: FTypePanel.Text := ' Encrypted Text';
  else
    FTypePanel.Text := ' Normal Text';
  end;
end;

procedure TfrmMain.UpdateUI;
begin
  { Nothing to enable or disable: every command stays available and explains
    itself when it cannot act (see the Warn calls in the handlers).  A disabled
    TSpeedButton renders its bitmap glyph as a faint engraving, which left the
    whole toolbar looking empty on a new document.  Kept as the hook the
    toolbar and menu were once driven from. }
end;
procedure TfrmMain.UpdateAll;
begin
  UpdateStatus;
  UpdateUI;
end;

procedure TfrmMain.Snapshot;
begin
  if FBusy then
    Exit;
  if txtNote.Text = FBaseText then
    Exit;
  FUndo.Add(FBaseText);
  while FUndo.Count > MaxUndo do
    FUndo.Delete(0);
  FBaseText := txtNote.Text;
  UpdateUI;
end;

procedure TfrmMain.SetNoteText(const S: string);
begin
  FBusy := True;
  try
    txtNote.Text := S;
    FBaseText := S;
  finally
    FBusy := False;
  end;
  UpdateAll;
end;

procedure TfrmMain.txtNoteChange(Sender: TObject);
begin
  if FBusy then
    Exit;
  UndoTimer.Enabled := False;
  UndoTimer.Enabled := True;
  UpdateAll;
end;

procedure TfrmMain.txtNoteKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  UpdateStatus;
  UpdateUI;
end;

procedure TfrmMain.txtNoteMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  UpdateStatus;
  UpdateUI;
end;

procedure TfrmMain.UndoTimerTimer(Sender: TObject);
begin
  UndoTimer.Enabled := False;
  Snapshot;
end;

{ --- commands ----------------------------------------------------------- }

procedure TfrmMain.DoNew;
begin
  if (txtNote.Text <> '') and
     (MessageDlg('Clear text for new document?', mtConfirmation,
       [mbYes, mbNo], 0) <> mrYes) then
    Exit;
  FUndo.Clear;
  SetNoteText('');
end;

procedure TfrmMain.DoOpen;
var
  Text: string;
begin
  if (txtNote.Text <> '') and
     (MessageDlg('Replace existing text with the contents of the selected file?',
       mtConfirmation, [mbYes, mbNo], 0) <> mrYes) then
    Exit;
  if not OpenDialog1.Execute(Handle) then
    Exit;
  try
    Text := TFile.ReadAllText(OpenDialog1.FileName, TEncoding.UTF8);
  except
    on E: Exception do
    begin
      Warn('The file could not be read: ' + E.Message);
      Exit;
    end;
  end;
  FUndo.Clear;
  SetNoteText(Text);
end;

procedure TfrmMain.DoSaveAs;
begin
  if txtNote.Text = '' then
  begin
    Warn('There is no text that can be saved.');
    Exit;
  end;
  if not SaveDialog1.Execute(Handle) then
    Exit;
  try
    TFile.WriteAllText(SaveDialog1.FileName, txtNote.Text, TEncoding.UTF8);
  except
    on E: Exception do
      Warn('The file could not be saved: ' + E.Message);
  end;
end;

procedure TfrmMain.DoEncrypt;
var
  Phrase, Confirm, Note: string;
  Plain: TBytes;
  NoPhrase: Boolean;
begin
  if Trim(txtNote.Text) = '' then
  begin
    Warn('There is no text to encrypt.');
    Exit;
  end;
  if NoteIsEncrypted and
     (MessageDlg('This text is already encrypted.  Are you sure you want to encrypt it again?',
       mtConfirmation, [mbYes, mbNo], 0) <> mrYes) then
    Exit;

  if not AskPhrase(pkEnter, Phrase, NoPhrase) then
    Exit;
  if NoPhrase then
    Phrase := ''
  else
  begin
    if Phrase = '' then
    begin
      Warn('A phrase is required, or tick "Scramble without a phrase".');
      Exit;
    end;
    if not AskPhrase(pkConfirm, Confirm, NoPhrase) then
      Exit;
    if Phrase <> Confirm then
    begin
      Warn('The phrases entered do not match.');
      Exit;
    end;
  end;

  Snapshot;
  Screen.Cursor := crHourGlass;
  try
    Plain := TEncoding.UTF8.GetBytes(txtNote.Text);
    try
      Note := EanBuildNote(Plain, Phrase, EanDefaultIterations, SelectedCipher);
    finally
      EanWipe(Plain);
    end;
  except
    on E: Exception do
    begin
      Screen.Cursor := crDefault;
      Warn('The text could not be encrypted: ' + E.Message);
      Exit;
    end;
  end;
  Screen.Cursor := crDefault;
  SetNoteText(Note);
  txtNote.SelStart := 0;
  txtNote.SelLength := 0;
  UpdateAll;
end;

procedure TfrmMain.DoDecrypt;
var
  Phrase, Text: string;
  Env: TEanEnvelope;
  Status: TEanOpenStatus;
  Detail: string;
  Plain: TBytes;
  NoPhrase: Boolean;
begin
  Text := txtNote.Text;
  if Trim(Text) = '' then
  begin
    Warn('There is no text to decrypt.');
    Exit;
  end;
  if not EanParseNote(Text, Env, Status, Detail) then
  begin
    Warn(EanStatusText(Status));
    Exit;
  end;

  { A scrambled note carries its own public key: no phrase, no prompt. }
  if SameText(Env.Kdf, EanKdfNone) then
    Phrase := ''
  else
  begin
    Phrase := '';
    if not AskPhrase(pkEnter, Phrase, NoPhrase,
      'This note is password-protected.  Enter phrase:') then
      Exit;
  end;

  Screen.Cursor := crHourGlass;
  try
    if not EanOpenNote(Text, Phrase, Plain, Status, Detail) then
    begin
      Screen.Cursor := crDefault;
      Warn(EanStatusText(Status));
      Exit;
    end;
    Snapshot;
    try
      SetNoteText(TEncoding.UTF8.GetString(Plain));
    finally
      EanWipe(Plain);
    end;
    txtNote.SelStart := 0;
    txtNote.SelLength := 0;
  finally
    Screen.Cursor := crDefault;
    UpdateAll;
  end;
end;

procedure TfrmMain.DoPaste;
begin
  if not Clipboard.HasFormat(CF_TEXT) then
  begin
    Warn('The clipboard contains no text that can be pasted.');
    Exit;
  end;
  Snapshot;
  txtNote.SelText := Clipboard.AsText;
  UpdateAll;
end;

procedure TfrmMain.DoDeleteSelection;
begin
  if txtNote.SelLength = 0 then
  begin
    Warn('You must select some text to delete.');
    Exit;
  end;
  Snapshot;
  txtNote.SelText := '';
  UpdateAll;
end;

procedure TfrmMain.DoUndo;
var
  Prev: string;
begin
  UndoTimer.Enabled := False;
  Snapshot;                  { flush typing still waiting on the pause timer }
  if FUndo.Count = 0 then
  begin
    Warn('No action can be undone at this time.');
    Exit;
  end;
  Prev := FUndo[FUndo.Count - 1];
  FUndo.Delete(FUndo.Count - 1);
  SetNoteText(Prev);
end;

procedure TfrmMain.DoProperties;
var
  P: TEanProperties;
  Env: TEanEnvelope;
  Status: TEanOpenStatus;
  Detail: string;
begin
  P.Size := TextBytes;
  P.DecryptedSize := -1;
  P.IsNote := EanParseNote(txtNote.Text, Env, Status, Detail);
  if P.IsNote then
  begin
    if SameText(Env.Kdf, EanKdfNone) then
    begin
      P.FormatInfo := Format('EAN/%d, %s, scrambled',
        [EanFormatVersion, EanCipherDisplayName(Env.Cipher)]);
      P.KdfInfo := 'none (no passphrase; anyone with the program can read it)';
    end
    else
    begin
      P.FormatInfo := Format('EAN/%d, %s, authenticated',
        [EanFormatVersion, EanCipherDisplayName(Env.Cipher)]);
      P.KdfInfo := Format('PBKDF2-HMAC-SHA256, %d iterations, %d-bit key',
        [Env.Iterations, Env.KeyBits]);
    end;
  end
  else
  begin
    P.FormatInfo := '';
    P.KdfInfo := '';
  end;
  ShowProperties(Self, P);
end;

{ --- menu handlers ------------------------------------------------------ }

procedure TfrmMain.mnuNewClick(Sender: TObject); begin DoNew; end;
procedure TfrmMain.mnuOpenClick(Sender: TObject); begin DoOpen; end;
procedure TfrmMain.mnuSaveAsClick(Sender: TObject); begin DoSaveAs; end;
procedure TfrmMain.mnuExitClick(Sender: TObject); begin Close; end;
procedure TfrmMain.mnuEncryptClick(Sender: TObject); begin DoEncrypt; end;
procedure TfrmMain.mnuDecryptClick(Sender: TObject); begin DoDecrypt; end;
procedure TfrmMain.mnuPropertiesClick(Sender: TObject); begin DoProperties; end;
procedure TfrmMain.mnuUndoClick(Sender: TObject); begin DoUndo; end;
procedure TfrmMain.mnuDeleteClick(Sender: TObject); begin DoDeleteSelection; end;
procedure TfrmMain.mnuPasteClick(Sender: TObject); begin DoPaste; end;

procedure TfrmMain.mnuCutClick(Sender: TObject);
begin
  if txtNote.SelLength = 0 then
  begin
    Warn('You must select some text to cut to the clipboard.');
    Exit;
  end;
  Snapshot;
  txtNote.CutToClipboard;
  UpdateAll;
end;

procedure TfrmMain.mnuCopyClick(Sender: TObject);
begin
  if txtNote.SelLength = 0 then
  begin
    Warn('You must select some text to copy to the clipboard.');
    Exit;
  end;
  txtNote.CopyToClipboard;
  UpdateAll;
end;

procedure TfrmMain.mnuSelectAllClick(Sender: TObject);
begin
  txtNote.SelectAll;
  UpdateAll;
end;

procedure TfrmMain.mnuFontClick(Sender: TObject);
begin
  FontDialog1.Font.Assign(txtNote.Font);
  if not FontDialog1.Execute(Handle) then
    Exit;
  FData.FontName := FontDialog1.Font.Name;
  FData.FontSize := FontDialog1.Font.Size;
  FData.FontBold := fsBold in FontDialog1.Font.Style;
  FData.FontItalic := fsItalic in FontDialog1.Font.Style;
  ApplyEditorStyle;
  SaveSettings;
end;

procedure TfrmMain.mnuTextColorClick(Sender: TObject);
begin
  TextColorDialog.Color := FData.FontColor;
  if not TextColorDialog.Execute(Handle) then
    Exit;
  FData.FontColor := TextColorDialog.Color;
  ApplyEditorStyle;
  SaveSettings;
end;

procedure TfrmMain.mnuBackColorClick(Sender: TObject);
begin
  BackColorDialog.Color := FData.BackColor;
  if not BackColorDialog.Execute(Handle) then
    Exit;
  FData.BackColor := BackColorDialog.Color;
  ApplyEditorStyle;
  SaveSettings;
end;

procedure TfrmMain.mnuWordWrapClick(Sender: TObject);
begin
  FData.WordWrap := not FData.WordWrap;
  ApplyEditorStyle;
  SaveSettings;
end;

procedure TfrmMain.mnuContentsClick(Sender: TObject);
begin
  ShowHelp(Self);
end;
procedure TfrmMain.mnuAboutClick(Sender: TObject);
begin
  ShowAbout(Self, FData.RegisteredName, DoRegister);
end;

procedure TfrmMain.DoRegister(Sender: TObject);
var
  Name: string;
begin
  if not AskRegistration(Name) then
    Exit;
  FData.RegisteredName := Name;
  SaveSettings;
  UpdateTitle;
  if Sender is TfrmAbout then
    TfrmAbout(Sender).RegisteredName := Name;
  MessageDlg('Thank you, ' + Name + '.' + sLineBreak + sLineBreak +
    'The Pro version gets your name on the About form, nothing more.' +
    sLineBreak + 'It''s free - what were you expecting?!?',
    mtInformation, [mbOK], 0);
end;

procedure TfrmMain.UpdateTitle;
begin
  if Trim(FData.RegisteredName) = '' then
    Caption := 'Encrypt-A-Note'
  else
    Caption := 'Encrypt-A-Note Pro';
  Application.Title := Caption;
end;

end.


