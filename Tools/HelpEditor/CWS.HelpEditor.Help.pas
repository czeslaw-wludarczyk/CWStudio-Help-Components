unit CWS.HelpEditor.Help;

{ The built-in help of the editor. The projects in Help\en and Help\pl are packed
  into CWSHelpEditor.Help.res by MakeHelp.ps1 and shown in the window of
  TCWSHelpManager. F1 is a command of the editor, so the manager leaves it alone. }

interface

uses
  FMX.Forms, CWS.Help.Fmx.HelpForm;

type
  TCWSHelpEditorHelp = class
  private
    FManager: TCWSHelpManager;
    FLanguage: string;
  public
    /// <summary>The help window takes its theme from AForm. ALanguage: 'en', 'pl' or
    /// '' for the language of Windows.</summary>
    constructor Create(AForm: TCommonCustomForm; const ALanguage: string);
    destructor Destroy; override;
    /// <summary>Opens the help window at a topic; an unknown id shows the home
    /// topic.</summary>
    procedure Show(const ATopicId: string);
    /// <summary>Changes the language and opens the help. An open window stays at its
    /// topic, a closed one opens at ATopicId.</summary>
    procedure ChooseLanguage(const ALanguage, ATopicId: string);
    procedure Hide;
    /// <summary>'en' or 'pl'.</summary>
    property Language: string read FLanguage;
  end;

implementation

uses
  Winapi.Windows, System.SysUtils, CWS.Help.Fmx.WinUI;

/// <summary>Polish for a Polish Windows, else English.</summary>
function WindowsLanguage: string;
begin
  if GetUserDefaultUILanguage and $3FF = LANG_POLISH then
    Result := 'pl'
  else
    Result := 'en';
end;

constructor TCWSHelpEditorHelp.Create(AForm: TCommonCustomForm; const ALanguage: string);
begin
  inherited Create;
  FLanguage := ALanguage;
  if FLanguage = '' then
    FLanguage := WindowsLanguage;
  FManager := TCWSHelpManager.Create(AForm);
  FManager.HandleF1 := False;
  TCWSHelpWinUISkin.Attach(FManager);
end;

destructor TCWSHelpEditorHelp.Destroy;
begin
  FManager.Free;
  inherited;
end;

procedure TCWSHelpEditorHelp.Show(const ATopicId: string);
begin
  // another name loads the other project
  FManager.ResourceName := 'HELP_' + FLanguage.ToUpper;
  FManager.Active := True;
  if not FManager.ShowTopic(ATopicId) then
    FManager.ShowHelp;
end;

procedure TCWSHelpEditorHelp.ChooseLanguage(const ALanguage, ATopicId: string);
var
  LTopic: string;
begin
  LTopic := ATopicId;
  if TCWSHelpForm.HasInstance and TCWSHelpForm.Instance.Visible and
    (TCWSHelpForm.Instance.Container.Topic <> nil) then
    LTopic := TCWSHelpForm.Instance.Container.Topic.Id;
  FLanguage := ALanguage;
  Show(LTopic);
end;

procedure TCWSHelpEditorHelp.Hide;
begin
  FManager.HideHelp;
end;

end.
