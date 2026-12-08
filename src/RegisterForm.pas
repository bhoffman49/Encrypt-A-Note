/// <summary> The registration dialog — the joke.  Name plus key, nothing else. </summary>
unit RegisterForm;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.UITypes, Vcl.Graphics, Vcl.Controls,
  Vcl.Forms, Vcl.StdCtrls, Vcl.Dialogs;

type
  TfrmRegister = class(TForm)
    lblName: TLabel;
    edtName: TEdit;
    lblKey: TLabel;
    edtKey: TEdit;
    lblHint: TLabel;
    btnOK: TButton;
    btnCancel: TButton;
    procedure btnOKClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
  public
    function EnteredName: string;
  end;

/// <summary> Shows the dialog; returns True and the name when the key checks out. </summary>
function AskRegistration(out AName: string): Boolean;

implementation

{$R *.dfm}

uses
  Ean.Registration;

function AskRegistration(out AName: string): Boolean;
var
  F: TfrmRegister;
begin
  AName := '';
  F := TfrmRegister.Create(nil);
  try
    Result := F.ShowModal = mrOk;
    if Result then
      AName := F.EnteredName;
  finally
    F.Free;
  end;
end;

function TfrmRegister.EnteredName: string;
begin
  Result := Trim(edtName.Text);
end;

procedure TfrmRegister.FormShow(Sender: TObject);
begin
  edtName.Text := '';
  edtKey.Text := '';
  ActiveControl := edtName;
end;

procedure TfrmRegister.btnOKClick(Sender: TObject);
begin
  if Trim(edtName.Text) = '' then
  begin
    MessageDlg('Enter a name first.', mtWarning, [mbOK], 0);
    ActiveControl := edtName;
    Exit;
  end;
  if Trim(edtKey.Text) = '' then
  begin
    MessageDlg('Enter the key that matches that name.', mtWarning, [mbOK], 0);
    ActiveControl := edtKey;
    Exit;
  end;
  if not EanKeyIsValid(edtName.Text, edtKey.Text) then
  begin
    MessageDlg('That key is not valid for that name.', mtWarning, [mbOK], 0);
    ActiveControl := edtKey;
    edtKey.SelectAll;
    Exit;
  end;
  ModalResult := mrOk;
end;

end.
