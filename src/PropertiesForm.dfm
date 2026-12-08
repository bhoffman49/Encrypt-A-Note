object frmProperties: TfrmProperties
  Left = 0
  Top = 0
  Caption = 'Text Properties'
  ClientHeight = 254
  ClientWidth = 470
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
  object lblSize: TLabel
    Left = 20
    Top = 22
    Width = 110
    Height = 20
    Alignment = taRightJustify
    AutoSize = False
    Caption = 'Size:'
  end
  object lblDecrypted: TLabel
    Left = 20
    Top = 56
    Width = 110
    Height = 20
    Alignment = taRightJustify
    AutoSize = False
    Caption = 'Decrypted size:'
  end
  object lblEncrypted: TLabel
    Left = 20
    Top = 90
    Width = 110
    Height = 20
    Alignment = taRightJustify
    AutoSize = False
    Caption = 'Encrypted:'
  end
  object lblFormat: TLabel
    Left = 20
    Top = 124
    Width = 110
    Height = 20
    Alignment = taRightJustify
    AutoSize = False
    Caption = 'Format:'
  end
  object lblKdf: TLabel
    Left = 20
    Top = 158
    Width = 110
    Height = 20
    Alignment = taRightJustify
    AutoSize = False
    Caption = 'Key derivation:'
  end
  object edtSize: TEdit
    Left = 140
    Top = 19
    Width = 310
    Height = 23
    Color = clBtnFace
    ReadOnly = True
    TabOrder = 0
  end
  object edtDecrypted: TEdit
    Left = 140
    Top = 53
    Width = 310
    Height = 23
    Color = clBtnFace
    ReadOnly = True
    TabOrder = 1
  end
  object edtEncrypted: TEdit
    Left = 140
    Top = 87
    Width = 310
    Height = 23
    Color = clBtnFace
    ReadOnly = True
    TabOrder = 2
  end
  object edtFormat: TEdit
    Left = 140
    Top = 121
    Width = 310
    Height = 23
    Color = clBtnFace
    ReadOnly = True
    TabOrder = 3
  end
  object edtKdf: TEdit
    Left = 140
    Top = 155
    Width = 310
    Height = 23
    Color = clBtnFace
    ReadOnly = True
    TabOrder = 4
  end
  object btnClose: TButton
    Left = 366
    Top = 204
    Width = 84
    Height = 28
    Cancel = True
    Caption = 'Close'
    ModalResult = 2
    TabOrder = 5
  end
end

