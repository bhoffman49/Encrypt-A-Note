/// <summary>
///   The passphrase dialog used for entering, confirming, and for the
///   "scramble only" mode that needs no phrase at all.
/// </summary>
unit PasswordForm;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.StdCtrls;

type
  TEanPhraseKind = (pkEnter, pkConfirm);

  TfrmPassword = class(TForm)
    lblPrompt: TLabel;
    edtPhrase: TEdit;
    chkShow: TCheckBox;
    chkNoPhrase: TCheckBox;
    lblWarn: TLabel;
    btnOK: TButton;
    btnCancel: TButton;
    procedure FormShow(Sender: TObject);
    procedure chkShowClick(Sender: TObject);
    procedure chkNoPhraseClick(Sender: TObject);
  private
    FKind: TEanPhraseKind;
    FPrompt: string;
  public
    function GetPhrase: string;
    function GetNoPhrase: Boolean;
    /// <summary> Overwrites and clears the phrase edit. Call only after the
    ///   phrase has been read; wiping earlier (e.g. in OnClose) loses it. </summary>
    procedure WipePhrase;
    property Kind: TEanPhraseKind read FKind write FKind;
    property Prompt: string read FPrompt write FPrompt;
    property Phrase: string read GetPhrase;
    property NoPhrase: Boolean read GetNoPhrase;
  end;

/// <summary>
///   Shows the dialog; True when the user pressed OK.  ANoPhrase is only ever
///   True from the enter dialog when "scramble only" was ticked.
/// </summary>
function AskPhrase(AKind: TEanPhraseKind; out Phrase: string;
  out ANoPhrase: Boolean; const APrompt: string = ''): Boolean;

implementation

{$R *.dfm}

function AskPhrase(AKind: TEanPhraseKind; out Phrase: string;
  out ANoPhrase: Boolean; const APrompt: string): Boolean;
var
  F: TfrmPassword;
begin
  Phrase := '';
  ANoPhrase := False;
  F := TfrmPassword.Create(nil);
  try
    F.Kind := AKind;
    F.Prompt := APrompt;
    Result := F.ShowModal = mrOk;
    if Result then
    begin
      ANoPhrase := F.NoPhrase;
      Phrase := F.Phrase;
    end;
    { Overwrite the edit buffer only AFTER the phrase has been read above.
      Doing this in OnClose wiped it before this function could read it. }
    F.WipePhrase;
  finally
    F.Free;
  end;
end;

function TfrmPassword.GetPhrase: string;
begin
  Result := edtPhrase.Text;
end;

function TfrmPassword.GetNoPhrase: Boolean;
begin
  Result := chkNoPhrase.Visible and chkNoPhrase.Checked;
end;

procedure TfrmPassword.FormShow(Sender: TObject);
begin
  chkNoPhrase.Visible := FKind = pkEnter;
  chkNoPhrase.Checked := False;
  lblWarn.Visible := False;
  edtPhrase.Enabled := True;

  if FPrompt <> '' then
  begin
    Caption := 'Password Protection';
    lblPrompt.Caption := FPrompt;
  end
  else
  case FKind of
    pkEnter:
      begin
        Caption := 'Password Protection';
        lblPrompt.Caption := 'Enter a phrase to protect this note:';
      end;
    pkConfirm:
      begin
        Caption := 'Confirm Phrase';
        lblPrompt.Caption := 'Re-enter the phrase to confirm:';
      end;
  end;
  edtPhrase.Text := '';
  chkShow.Checked := False;
  edtPhrase.PasswordChar := '*';
  ActiveControl := edtPhrase;
end;

procedure TfrmPassword.WipePhrase;
begin
  { Best effort only, not a guarantee (docs\CRYPTO.md, Key material handling):
    overwrite the typed phrase before the edit control, and the Win32 window
    text buffer behind it, is torn down -- so what gets freed is filler, not
    the phrase.  Must run AFTER the caller has read the phrase (see AskPhrase);
    an earlier OnClose wipe lost it before encryption could read it. }
  if edtPhrase.Text <> '' then
    edtPhrase.Text := StringOfChar('0', Length(edtPhrase.Text));
  edtPhrase.Text := '';
end;

procedure TfrmPassword.chkShowClick(Sender: TObject);
begin
  if chkShow.Checked then
    edtPhrase.PasswordChar := #0
  else
    edtPhrase.PasswordChar := '*';
end;

procedure TfrmPassword.chkNoPhraseClick(Sender: TObject);
begin
  edtPhrase.Enabled := not chkNoPhrase.Checked;
  if chkNoPhrase.Checked then
    edtPhrase.Color := clBtnFace
  else
    edtPhrase.Color := clWindow;
  if chkNoPhrase.Checked then
    edtPhrase.Text := '';
  lblWarn.Visible := chkNoPhrase.Checked;
  if chkNoPhrase.Checked then
    ActiveControl := btnOK
  else
    ActiveControl := edtPhrase;
end;

end.
