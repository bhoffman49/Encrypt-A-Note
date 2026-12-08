object frmPassword: TfrmPassword
  Left = 0
  Top = 0
  Caption = 'Password Protection'
  ClientHeight = 212
  ClientWidth = 412
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  OldCreateOrder = False
  Position = poScreenCenter
  OnClose = FormClose
  OnShow = FormShow
  PixelsPerInch = 96
  TextHeight = 15
  object lblPrompt: TLabel
    Left = 16
    Top = 16
    Width = 380
    Height = 34
    AutoSize = False
    Caption = 'Enter a phrase to protect this note:'
    WordWrap = True
  end
  object lblWarn: TLabel
    Left = 32
    Top = 120
    Width = 364
    Height = 32
    AutoSize = False
    Caption = 'Anyone who has Encrypt-A-Note can read this.  It hides the text from casual readers and nothing more.'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clGrayText
    Font.Height = -11
    Font.Name = 'Segoe UI'
    Font.Style = []
    ParentFont = False
    Visible = False
    WordWrap = True
  end
  object edtPhrase: TEdit
    Left = 16
    Top = 58
    Width = 380
    Height = 25
    MaxLength = 1024
    PasswordChar = '*'
    TabOrder = 0
  end
  object chkShow: TCheckBox
    Left = 16
    Top = 92
    Width = 120
    Height = 21
    Caption = 'Show phrase'
    TabOrder = 1
    OnClick = chkShowClick
  end
  object chkNoPhrase: TCheckBox
    Left = 152
    Top = 92
    Width = 244
    Height = 21
    Caption = 'Scramble without a phrase'
    TabOrder = 2
    OnClick = chkNoPhraseClick
  end
  object btnOK: TButton
    Left = 232
    Top = 164
    Width = 80
    Height = 28
    Caption = 'OK'
    Default = True
    ModalResult = 1
    TabOrder = 3
  end
  object btnCancel: TButton
    Left = 316
    Top = 164
    Width = 80
    Height = 28
    Caption = 'Cancel'
    Cancel = True
    ModalResult = 2
    TabOrder = 4
  end
end
