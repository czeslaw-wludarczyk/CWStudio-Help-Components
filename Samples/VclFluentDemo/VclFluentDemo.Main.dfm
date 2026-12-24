object MainForm: TMainForm
  Left = 0
  Top = 0
  Caption = 'CWSHelp Fluent demo'
  ClientHeight = 720
  ClientWidth = 1080
  Color = clBtnFace
  Constraints.MinHeight = 400
  Constraints.MinWidth = 1030
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  OnShow = FormShow
  TextHeight = 15
  object TopBar: TPanel
    Left = 0
    Top = 0
    Width = 1080
    Height = 48
    Align = alTop
    BevelOuter = bvNone
    ParentBackground = False
    ShowCaption = False
    TabOrder = 0
    object CreditText: TLabel
      AlignWithMargins = True
      Left = 764
      Top = 0
      Width = 300
      Height = 48
      Margins.Left = 0
      Margins.Top = 0
      Margins.Right = 16
      Margins.Bottom = 0
      Align = alRight
      Alignment = taRightJustify
      Caption = 'Uses CWStudio components by Czes'#322'aw W'#322'udarczyk'
      Layout = tlCenter
    end
    object ThemeButton: TCWSButton
      Left = 8
      Top = 8
      Width = 120
      Height = 32
      TabOrder = 0
      TabStop = True
      Caption = 'Theme'
      CaptionAlignment = taCenter
      OnClick = ThemeButtonClick
    end
    object AccentButton: TCWSButton
      Left = 136
      Top = 8
      Width = 120
      Height = 32
      TabOrder = 1
      TabStop = True
      Caption = 'Accent'
      CaptionAlignment = taCenter
      OnClick = AccentButtonClick
    end
    object HelpButton: TCWSButton
      Left = 280
      Top = 8
      Width = 96
      Height = 32
      TabOrder = 2
      TabStop = True
      Caption = 'Help (F1)'
      CaptionAlignment = taCenter
      OnClick = HelpButtonClick
    end
    object Ctx100Button: TCWSButton
      Left = 384
      Top = 8
      Width = 96
      Height = 32
      TabOrder = 3
      TabStop = True
      Caption = 'Context 100'
      CaptionAlignment = taCenter
      OnClick = HelpButtonClick
    end
    object Ctx200Button: TCWSButton
      Left = 488
      Top = 8
      Width = 96
      Height = 32
      TabOrder = 4
      TabStop = True
      Caption = 'Context 200'
      CaptionAlignment = taCenter
      OnClick = HelpButtonClick
    end
    object TreeButton: TCWSButton
      Left = 592
      Top = 8
      Width = 112
      Height = 32
      TabOrder = 5
      TabStop = True
      Caption = 'Tree options'
      CaptionAlignment = taCenter
      OnClick = TreeButtonClick
    end
  end
  object Help: TCWSHelpContainer
    Left = 0
    Top = 48
    Width = 1080
    Height = 672
    Align = alClient
    TabOrder = 1
  end
  object TreeMenu: TCWSPopupMenu
    Left = 920
    Top = 80
  end
  object HelpManager: TCWSHelpManager
    FormCaption = 'CWSHelp Fluent demo - F1 help'
    Active = True
    Left = 1000
    Top = 80
  end
end
