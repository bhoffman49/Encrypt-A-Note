object frmHelp: TfrmHelp
  Left = 0
  Top = 0
  Caption = 'Encrypt-A-Note Help'
  ClientHeight = 482
  ClientWidth = 664
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  OldCreateOrder = False
  Position = poScreenCenter
  OnCreate = FormCreate
  PixelsPerInch = 96
  TextHeight = 15
  object lstTopics: TListBox
    Left = 8
    Top = 8
    Width = 196
    Height = 424
    ItemHeight = 17
    TabOrder = 0
    OnClick = lstTopicsClick
  end
  object memBody: TMemo
    Left = 212
    Top = 8
    Width = 444
    Height = 424
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -12
    Font.Name = 'Segoe UI'
    Font.Style = []
    Lines.Strings = (
      '')
    ParentFont = False
    ReadOnly = True
    ScrollBars = ssVertical
    TabOrder = 1
    WantReturns = False
    WordWrap = True
  end
  object btnClose: TButton
    Left = 576
    Top = 444
    Width = 80
    Height = 28
    Cancel = True
    Caption = 'Close'
    Default = True
    ModalResult = 1
    TabOrder = 2
  end
end
