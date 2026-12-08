/// <summary> About box: what this is, what it does, what it does not claim. </summary>
unit AboutForm;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, Vcl.Graphics, Vcl.Controls,
  Vcl.Forms, Vcl.StdCtrls;

type
  TfrmAbout = class(TForm)
    lblTitle: TLabel;
    lblVersion: TLabel;
    lblTagLine: TLabel;
    lblCrypto: TLabel;
    lblPQ: TLabel;
    lblRegistered: TLabel;
    lblCopyright: TLabel;
    btnRegister: TButton;
    btnOK: TButton;
    procedure btnRegisterClick(Sender: TObject);
  private
    FRegisteredName: string;
    FOnRegister: TNotifyEvent;
    procedure SetRegisteredName(const Value: string);
  public
    property RegisteredName: string read FRegisteredName write SetRegisteredName;
    /// <summary> Called when the user presses Register; the owner does the work. </summary>
    property OnRegister: TNotifyEvent read FOnRegister write FOnRegister;
  end;

procedure ShowAbout(AOwner: TComponent; const ARegisteredName: string;
  const AOnRegister: TNotifyEvent);

implementation

uses
  Ean.AppInfo;

{$R *.dfm}

procedure ShowAbout(AOwner: TComponent; const ARegisteredName: string;
  const AOnRegister: TNotifyEvent);
var
  F: TfrmAbout;
begin
  F := TfrmAbout.Create(AOwner);
  try
    F.RegisteredName := ARegisteredName;
    F.OnRegister := AOnRegister;
    F.ShowModal;
  finally
    F.Free;
  end;
end;

procedure TfrmAbout.SetRegisteredName(const Value: string);
begin
  FRegisteredName := Value;
  if Trim(FRegisteredName) = '' then
  begin
    lblRegistered.Caption := '';
    lblTitle.Caption := 'Encrypt-A-Note';
    btnRegister.Visible := True;
  end
  else
  begin
    lblRegistered.Caption := 'Registered to: ' + FRegisteredName;
    lblTitle.Caption := 'Encrypt-A-Note Pro';
    btnRegister.Visible := False;
  end;
end;

procedure TfrmAbout.btnRegisterClick(Sender: TObject);
begin
  if Assigned(FOnRegister) then
    FOnRegister(Self);
end;

end.
