object frmMain: TfrmMain
  Left = 240
  Top = 180
  Width = 736
  Height = 519
  Caption = 'Encrypt-A-Note'
  Color = clBtnFace
  Constraints.MinHeight = 380
  Constraints.MinWidth = 736
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Menu = MainMenu
  OldCreateOrder = False
  Position = poDefaultPosOnly
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  OnCloseQuery = FormCloseQuery
  PixelsPerInch = 96
  TextHeight = 15
  object panToolbar: TPanel
    Left = 0
    Top = 0
    Width = 720
    Height = 44
    Align = alTop
    BevelOuter = bvNone
    TabOrder = 0
    object btnNew: TSpeedButton
      Left = 8
      Top = 8
      Width = 28
      Height = 28
      Hint = 'New (Ctrl+N)'
      Flat = True
      ParentShowHint = False
      ShowHint = True
      OnClick = mnuNewClick
    end
    object btnOpen: TSpeedButton
      Left = 40
      Top = 8
      Width = 28
      Height = 28
      Hint = 'Open file (Ctrl+O)'
      Flat = True
      ParentShowHint = False
      ShowHint = True
      OnClick = mnuOpenClick
    end
    object btnSave: TSpeedButton
      Left = 72
      Top = 8
      Width = 28
      Height = 28
      Hint = 'Save file as (Ctrl+S)'
      Flat = True
      ParentShowHint = False
      ShowHint = True
      OnClick = mnuSaveAsClick
    end
    object sep1: TPanel
      Left = 108
      Top = 10
      Width = 1
      Height = 24
      BevelOuter = bvNone
      Color = clBtnShadow
      ParentBackground = False
      TabOrder = 1
    end
    object btnCut: TSpeedButton
      Left = 116
      Top = 8
      Width = 28
      Height = 28
      Hint = 'Cut (Ctrl+X)'
      Flat = True
      ParentShowHint = False
      ShowHint = True
      OnClick = mnuCutClick
    end
    object btnCopy: TSpeedButton
      Left = 148
      Top = 8
      Width = 28
      Height = 28
      Hint = 'Copy (Ctrl+C)'
      Flat = True
      ParentShowHint = False
      ShowHint = True
      OnClick = mnuCopyClick
    end
    object btnPaste: TSpeedButton
      Left = 180
      Top = 8
      Width = 28
      Height = 28
      Hint = 'Paste (Ctrl+V)'
      Flat = True
      ParentShowHint = False
      ShowHint = True
      OnClick = mnuPasteClick
    end
    object btnSelectAll: TSpeedButton
      Left = 212
      Top = 8
      Width = 28
      Height = 28
      Hint = 'Select all'
      Flat = True
      ParentShowHint = False
      ShowHint = True
      OnClick = mnuSelectAllClick
    end
    object btnDelete: TSpeedButton
      Left = 244
      Top = 8
      Width = 28
      Height = 28
      Hint = 'Delete selection (Ctrl+Del)'
      Flat = True
      ParentShowHint = False
      ShowHint = True
      OnClick = mnuDeleteClick
    end
    object btnUndo: TSpeedButton
      Left = 276
      Top = 8
      Width = 28
      Height = 28
      Hint = 'Undo (Ctrl+Z)'
      Flat = True
      ParentShowHint = False
      ShowHint = True
      OnClick = mnuUndoClick
    end
    object sep2: TPanel
      Left = 312
      Top = 10
      Width = 1
      Height = 24
      BevelOuter = bvNone
      Color = clBtnShadow
      ParentBackground = False
      TabOrder = 2
    end
    object btnEncrypt: TSpeedButton
      Left = 320
      Top = 6
      Width = 84
      Height = 32
      Hint = 'Encrypt (Ctrl+E)'
      Caption = 'Encrypt'
      Flat = False
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -12
      Font.Name = 'Segoe UI Semibold'
      Font.Style = []
      ParentFont = False
      ParentShowHint = False
      ShowHint = True
      OnClick = mnuEncryptClick
    end
    object btnDecrypt: TSpeedButton
      Left = 408
      Top = 6
      Width = 84
      Height = 32
      Hint = 'Decrypt (Ctrl+D)'
      Caption = 'Decrypt'
      Flat = False
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -12
      Font.Name = 'Segoe UI Semibold'
      Font.Style = []
      ParentFont = False
      ParentShowHint = False
      ShowHint = True
      OnClick = mnuDecryptClick
    end
    object sep3: TPanel
      Left = 500
      Top = 10
      Width = 1
      Height = 24
      BevelOuter = bvNone
      Color = clBtnShadow
      ParentBackground = False
      TabOrder = 3
    end
    object cbCipher: TComboBox
      Left = 508
      Top = 10
      Width = 200
      Height = 25
      Style = csDropDownList
      TabOrder = 4
      OnChange = cbCipherChange
    end
  end
  object panEditor: TPanel
    Left = 0
    Top = 44
    Width = 720
    Height = 409
    Align = alClient
    BevelOuter = bvNone
    TabOrder = 1
    object txtNote: TMemo
      Left = 6
      Top = 6
      Width = 708
      Height = 397
      Anchors = [akLeft, akTop, akRight, akBottom]
      BorderStyle = bsNone
      Ctl3D = False
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Consolas'
      Font.Style = []
      HideSelection = False
      ParentCtl3D = False
      ScrollBars = ssBoth
      TabOrder = 0
      WantTabs = True
      OnChange = txtNoteChange
      OnKeyUp = txtNoteKeyUp
      OnMouseUp = txtNoteMouseUp
    end
  end
  object StatusBar: TStatusBar
    Left = 0
    Top = 453
    Width = 720
    Height = 26
    Panels = <>
    SimplePanel = False
    SizeGrip = True
  end
  object MainMenu: TMainMenu
    Left = 8
    Top = 56
    object mnuAction: TMenuItem
      Caption = '&Action'
      object mnuNew: TMenuItem
        Caption = '&New'
        ShortCut = 16462
        OnClick = mnuNewClick
      end
      object mnuOpen: TMenuItem
        Caption = '&Open File...'
        ShortCut = 16463
        OnClick = mnuOpenClick
      end
      object mnuSaveAs: TMenuItem
        Caption = '&Save File As...'
        ShortCut = 16467
        OnClick = mnuSaveAsClick
      end
      object mnuSepA1: TMenuItem
        Caption = '-'
      end
      object mnuEncrypt: TMenuItem
        Caption = '&Encrypt'
        ShortCut = 16453
        OnClick = mnuEncryptClick
      end
      object mnuDecrypt: TMenuItem
        Caption = '&Decrypt'
        ShortCut = 16452
        OnClick = mnuDecryptClick
      end
      object mnuSepA2: TMenuItem
        Caption = '-'
      end
      object mnuProperties: TMenuItem
        Caption = 'Text &Properties...'
        ShortCut = 16468
        OnClick = mnuPropertiesClick
      end
      object mnuSepA3: TMenuItem
        Caption = '-'
      end
      object mnuExit: TMenuItem
        Caption = 'E&xit'
        OnClick = mnuExitClick
      end
    end
    object mnuEdit: TMenuItem
      Caption = '&Edit'
      object mnuUndo: TMenuItem
        Caption = '&Undo'
        ShortCut = 16474
        OnClick = mnuUndoClick
      end
      object mnuSepE1: TMenuItem
        Caption = '-'
      end
      object mnuCut: TMenuItem
        Caption = 'Cu&t'
        ShortCut = 16472
        OnClick = mnuCutClick
      end
      object mnuCopy: TMenuItem
        Caption = '&Copy'
        ShortCut = 16451
        OnClick = mnuCopyClick
      end
      object mnuPaste: TMenuItem
        Caption = '&Paste'
        ShortCut = 16470
        OnClick = mnuPasteClick
      end
      object mnuDelete: TMenuItem
        Caption = '&Delete'
        ShortCut = 16430
        OnClick = mnuDeleteClick
      end
      object mnuSelectAll: TMenuItem
        Caption = 'Se&lect All'
        OnClick = mnuSelectAllClick
      end
    end
    object mnuOptions: TMenuItem
      Caption = '&Options'
      object mnuFont: TMenuItem
        Caption = '&Font...'
        OnClick = mnuFontClick
      end
      object mnuTextColor: TMenuItem
        Caption = '&Text Color...'
        OnClick = mnuTextColorClick
      end
      object mnuBackColor: TMenuItem
        Caption = '&Background Color...'
        OnClick = mnuBackColorClick
      end
      object mnuSepO1: TMenuItem
        Caption = '-'
      end
      object mnuWordWrap: TMenuItem
        Caption = 'Word Wrap'
        OnClick = mnuWordWrapClick
      end
    end
    object mnuHelp: TMenuItem
      Caption = '&Help'
      object mnuContents: TMenuItem
        Caption = '&Contents'
        ShortCut = 112
        OnClick = mnuContentsClick
      end
      object mnuSepH1: TMenuItem
        Caption = '-'
      end
      object mnuAbout: TMenuItem
        Caption = '&About...'
        OnClick = mnuAboutClick
      end
    end
  end
  object OpenDialog1: TOpenDialog
    DefaultExt = 'ean'
    Filter = 'Encrypt-A-Note (*.ean)|*.ean|Text (*.txt)|*.txt|All Files (*.*)|*.*'
    Options = [ofHideReadOnly, ofNoChangeDir, ofPathMustExist, ofFileMustExist]
    Title = 'Open File'
    Left = 48
    Top = 56
  end
  object SaveDialog1: TSaveDialog
    DefaultExt = 'ean'
    Filter = 'Encrypt-A-Note (*.ean)|*.ean|Text (*.txt)|*.txt|All Files (*.*)|*.*'
    Options = [ofOverwritePrompt, ofHideReadOnly, ofNoChangeDir, ofPathMustExist]
    Title = 'Save File'
    Left = 88
    Top = 56
  end
  object FontDialog1: TFontDialog
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'Consolas'
    Font.Style = []
    MaxFontSize = 32
    MinFontSize = 6
    Options = [fdLimitSize]
    Left = 128
    Top = 56
  end
  object TextColorDialog: TColorDialog
    Left = 168
    Top = 56
  end
  object BackColorDialog: TColorDialog
    Left = 208
    Top = 56
  end
  object UndoTimer: TTimer
    Enabled = False
    Interval = 800
    OnTimer = UndoTimerTimer
    Left = 248
    Top = 56
  end
end
