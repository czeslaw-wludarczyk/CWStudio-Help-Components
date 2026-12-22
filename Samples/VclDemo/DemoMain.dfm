object MainForm: TMainForm
  Left = 0
  Top = 0
  Caption = 'CWSHelp VCL demo'
  ClientHeight = 680
  ClientWidth = 1040
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  OnShow = FormShow
  TextHeight = 15
  object PanelOptions: TPanel
    Left = 0
    Top = 0
    Width = 1040
    Height = 40
    Align = alTop
    BevelOuter = bvNone
    ParentBackground = False
    TabOrder = 0
    object LabelRender: TLabel
      Left = 392
      Top = 13
      Width = 50
      Height = 15
      Caption = 'Renderer:'
    end
    object LabelZoom: TLabel
      Left = 590
      Top = 13
      Width = 33
      Height = 15
      Caption = 'Zoom:'
    end
    object CheckDark: TCheckBox
      Left = 12
      Top = 11
      Width = 80
      Height = 19
      Caption = 'Dark style'
      TabOrder = 0
      OnClick = CheckDarkClick
    end
    object CheckWrap: TCheckBox
      Left = 96
      Top = 11
      Width = 80
      Height = 19
      Caption = 'Wrap code'
      TabOrder = 1
      OnClick = CheckWrapClick
    end
    object CheckHighlight: TCheckBox
      Left = 182
      Top = 11
      Width = 100
      Height = 19
      Caption = 'Highlight code'
      Checked = True
      State = cbChecked
      TabOrder = 2
      OnClick = CheckHighlightClick
    end
    object CheckOutline: TCheckBox
      Left = 290
      Top = 11
      Width = 90
      Height = 19
      Caption = 'Left panel'
      Checked = True
      State = cbChecked
      TabOrder = 3
      OnClick = CheckOutlineClick
    end
    object ComboRender: TComboBox
      Left = 448
      Top = 9
      Width = 120
      Height = 23
      Style = csDropDownList
      ItemIndex = 0
      TabOrder = 4
      Text = 'Auto'
      OnChange = ComboRenderChange
      Items.Strings = (
        'Auto'
        'Direct2D'
        'GDI')
    end
    object ComboZoom: TComboBox
      Left = 628
      Top = 9
      Width = 80
      Height = 23
      Style = csDropDownList
      ItemIndex = 2
      TabOrder = 5
      Text = '100%'
      OnChange = ComboZoomChange
      Items.Strings = (
        '75%'
        '90%'
        '100%'
        '125%'
        '150%'
        '200%')
    end
    object LabelEngine: TLabel
      Left = 724
      Top = 13
      Width = 3
      Height = 15
    end
    object CheckZip: TCheckBox
      Left = 840
      Top = 11
      Width = 190
      Height = 19
      Caption = 'Load Samples\HelpPack.zip'
      TabOrder = 6
      OnClick = CheckZipClick
    end
  end
  object PanelF1: TPanel
    Left = 0
    Top = 40
    Width = 1040
    Height = 44
    Align = alTop
    BevelOuter = bvNone
    ParentBackground = False
    TabOrder = 1
    object LabelF1: TLabel
      Left = 12
      Top = 14
      Width = 240
      Height = 15
      Caption = 'F1 demo - focus a control and press F1:'
    end
    object EditStart: TEdit
      Left = 262
      Top = 10
      Width = 150
      Height = 23
      HelpContext = 100
      TabOrder = 0
      Text = 'HelpContext 100'
    end
    object ButtonInstall: TButton
      Left = 422
      Top = 9
      Width = 150
      Height = 25
      HelpContext = 200
      Caption = 'Install (200)'
      TabOrder = 1
    end
    object CheckFeature: TCheckBox
      Left = 582
      Top = 12
      Width = 130
      Height = 19
      HelpContext = 300
      Caption = 'Feature (300)'
      TabOrder = 2
    end
    object ButtonHelp: TButton
      Left = 722
      Top = 9
      Width = 130
      Height = 25
      Caption = 'Help window'
      TabOrder = 3
      OnClick = ButtonHelpClick
    end
    object ButtonSearch: TButton
      Left = 860
      Top = 9
      Width = 130
      Height = 25
      Caption = 'Search help...'
      TabOrder = 4
      OnClick = ButtonSearchClick
    end
  end
end
