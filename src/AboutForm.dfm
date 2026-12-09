object frmAbout: TfrmAbout
  Left = 0
  Top = 0
  Caption = 'About Encrypt-A-Note'
  ClientHeight = 330
  ClientWidth = 468
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  OldCreateOrder = False
  Position = poScreenCenter
  PixelsPerInch = 96
  TextHeight = 15
  object lblTitle: TLabel
    Left = 24
    Top = 18
    Width = 420
    Height = 37
    Caption = 'Encrypt-A-Note'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -27
    Font.Name = 'Segoe UI Semibold'
    Font.Style = []
    ParentFont = False
  end
  object lblVersion: TLabel
    Left = 27
    Top = 58
    Width = 300
    Height = 17
    Caption = 'Version 0.1.1'
  end
  object lblTagLine: TLabel
    Left = 27
    Top = 84
    Width = 400
    Height = 17
    Caption = 'Passphrase-protected notes for e-mail and chat.'
  end
  object lblCrypto: TLabel
    Left = 27
    Top = 112
    Width = 414
    Height = 64
    AutoSize = False
    Caption = 'AES-256-GCM, AES-256-CBC + HMAC-SHA256 or ChaCha20-Poly1305, keyed by PBKDF2-HMAC-SHA256 (600,000 iterations, 16-byte salt).  All three are authenticated: a wrong phrase or an altered note fails instead of producing garbage.'
    WordWrap = True
  end
  object lblPQ: TLabel
    Left = 27
    Top = 190
    Width = 414
    Height = 41
    AutoSize = False
    Caption = 'Developed by: Brian Hoffman'#13#10'Site: https://www.level103.com'
    WordWrap = True
  end
  object lblRegistered: TLabel
    Left = 27
    Top = 234
    Width = 414
    Height = 22
    Caption = ''
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clGreen
    Font.Height = -16
    Font.Name = 'Segoe UI'
    Font.Style = [fsBold]
    ParentFont = False
  end
  object lblCopyright: TLabel
    Left = 27
    Top = 258
    Width = 300
    Height = 17
    Caption = 'Free software.  No registration, no nag screen.'
  end
  object btnRegister: TButton
    Left = 256
    Top = 284
    Width = 88
    Height = 30
    Caption = 'Register...'
    TabOrder = 1
    OnClick = btnRegisterClick
  end
  object btnOK: TButton
    Left = 352
    Top = 284
    Width = 88
    Height = 30
    Caption = 'OK'
    Default = True
    ModalResult = 1
    TabOrder = 2
  end
end
