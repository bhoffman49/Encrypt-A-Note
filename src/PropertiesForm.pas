/// <summary> "Text Properties": what the editor currently holds. </summary>
unit PropertiesForm;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, Vcl.Graphics, Vcl.Controls,
  Vcl.Forms, Vcl.StdCtrls;

type
  TEanProperties = record
    Size: Int64;
    DecryptedSize: Int64;
    IsNote: Boolean;
    FormatInfo: string;
    KdfInfo: string;
  end;

  TfrmProperties = class(TForm)
    lblSize: TLabel;
    lblDecrypted: TLabel;
    lblEncrypted: TLabel;
    lblFormat: TLabel;
    lblKdf: TLabel;
    edtSize: TEdit;
    edtDecrypted: TEdit;
    edtEncrypted: TEdit;
    edtFormat: TEdit;
    edtKdf: TEdit;
    btnClose: TButton;
  public
    procedure Load(const P: TEanProperties);
  end;

procedure ShowProperties(AOwner: TComponent; const P: TEanProperties);

implementation

{$R *.dfm}

procedure ShowProperties(AOwner: TComponent; const P: TEanProperties);
var
  F: TfrmProperties;
begin
  F := TfrmProperties.Create(AOwner);
  try
    F.Load(P);
    F.ShowModal;
  finally
    F.Free;
  end;
end;

procedure TfrmProperties.Load(const P: TEanProperties);
begin
  edtSize.Text := Format('%d bytes', [P.Size]);
  if P.IsNote then
  begin
    edtEncrypted.Text := 'Yes';
    if P.DecryptedSize >= 0 then
      edtDecrypted.Text := Format('%d bytes', [P.DecryptedSize])
    else
      edtDecrypted.Text := 'unknown (needs the phrase)';
    edtFormat.Text := P.FormatInfo;
    edtKdf.Text := P.KdfInfo;
  end
  else
  begin
    edtEncrypted.Text := 'No';
    edtDecrypted.Text := 'n/a';
    edtFormat.Text := 'plain text';
    edtKdf.Text := 'n/a';
  end;
end;

end.
