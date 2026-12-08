object frmRegister: TfrmRegister
  Left = 0
  Top = 0
  Caption = 'Registration'
  ClientHeight = 218
  ClientWidth = 448
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  OldCreateOrder = False
  Position = poScreenCenter
  OnShow = FormShow
  PixelsPerInch = 96
  TextHeight = 15
  object lblName: TLabel
    Left = 16
    Top = 16
    Width = 70
    Height = 15
    Caption = 'Full name:'
  end
  object lblKey: TLabel
    Left = 16
    Top = 74
    Width = 92
    Height = 15
    Caption = 'Activation key:'
  end
  object lblHint: TLabel
    Left = 16
    Top = 120
    Width = 416
    Height = 34
    AutoSize = False
    Caption = 'Nothing gets unlocked — a valid key only earns you the right to see your own name in the About box.'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clGrayText
    Font.Height = -11
    Font.Name = 'Segoe UI'
    Font.Style = []
    ParentFont = False
    WordWrap = True
  end
  object edtName: TEdit
    Left = 16
    Top = 36
    Width = 416
    Height = 25
    MaxLength = 120
    TabOrder = 0
  end
  object edtKey: TEdit
    Left = 16
    Top = 92
    Width = 416
    Height = 25
    MaxLength = 40
    TabOrder = 1
  end
  object btnOK: TButton
    Left = 268
    Top = 172
    Width = 80
    Height = 28
    Caption = 'Register'
    Default = True
    TabOrder = 2
    OnClick = btnOKClick
  end
  object btnCancel: TButton
    Left = 352
    Top = 172
    Width = 80
    Height = 28
    Cancel = True
    Caption = 'Cancel'
    ModalResult = 2
    TabOrder = 3
  end
end
