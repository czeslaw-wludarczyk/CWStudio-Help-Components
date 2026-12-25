unit CWS.Help.Fmx.HelpForm;

{ F1 / help window integration for FMX.

  TCWSHelpForm    - non-modal form hosting a TCWSHelpContainer. Built in code
                    (no .fmx file); one shared instance (TCWSHelpForm.Instance).
                    A manager can use a descendant with another window frame
                    (TCWSHelpManager.FormClass).
  TCWSHelpManager - non-visual component. Loads the help project, registers it
                    with the help system (System.HelpIntfs) and, because FMX has
                    no F1 routing of its own, hooks the OnKeyDown event of every
                    form (see HookForm): F1 walks from the focused control up
                    the parents to the first HelpContext / HelpKeyword and opens
                    the topic in the help form.

  Hook details: the previous OnKeyDown handler of a form is called first and is
  chained; if it consumes F1 (Key = 0) the manager does nothing. Forms are
  hooked when the manager becomes active (all forms of Screen), when they are
  shown or activated (TFormBeforeShownMessage / TFormActivateMessage) and a
  handler assigned later by the application is re-chained on activation.
  Removal restores the previous handler. }

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes, System.Messaging,
  System.Generics.Collections, System.HelpIntfs,
  FMX.Types, FMX.Controls, FMX.Forms,
  CWS.Help.Core.Style, CWS.Help.Core.Content, CWS.Help.Core.Project, CWS.Help.Core.HelpSystem,
  CWS.Help.Core.Viewer, CWS.Help.Core.Texts, CWS.Help.Fmx.Container;

type
  TCWSHelpForm = class;
  TCWSHelpFormClass = class of TCWSHelpForm;

  /// <summary>Help window with a TCWSHelpContainer. Use Instance to get the
  /// shared window; free it with ReleaseInstance (done in finalization).</summary>
  TCWSHelpForm = class(TForm)
  private
    FContainer: TCWSHelpContainer;
    FDefaultCaption: string;
    procedure ContainerTextsChange(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
  public
    constructor Create(AOwner: TComponent); override;
    constructor CreateNew(AOwner: TComponent; Dummy: NativeInt = 0); override;
    /// <summary>The shared help window (created on first use).</summary>
    class function Instance: TCWSHelpForm; static;
    /// <summary>The shared help window as an object of exactly AClass: a window of
    /// another class is freed and created again.</summary>
    class function InstanceOf(AClass: TCWSHelpFormClass): TCWSHelpForm; static;
    class function HasInstance: Boolean; static;
    /// <summary>Frees the shared window (safe when none exists).</summary>
    class procedure ReleaseInstance; static;
    /// <summary>Shows the window (restores / activates it when already open).</summary>
    procedure Display;
    property Container: TCWSHelpContainer read FContainer;
  end;

  /// <summary>Event about the help window of a manager.</summary>
  TCWSHelpFormEvent = procedure(Sender: TObject; AForm: TCWSHelpForm) of object;

  TCWSHelpManager = class(TComponent)
  private type
    THook = record
      Form: TCommonCustomForm;
      Previous: TKeyEvent;
    end;
  private
    FContentPath: string;
    FResourceName: string;
    FFormCaption: string;
    FHomeTopic: string;
    FTreeOptions: TCWSHelpTreeOptions;
    FTexts: TCWSHelpTexts;
    FStylePreset: TCWSHelpStylePreset;
    FOnApplyStyle: TCWSHelpFormEvent;
    FFormClass: TCWSHelpFormClass;
    FActive: Boolean;
    FHandleF1: Boolean;
    FExternalProject: TCWSHelpProject;
    FOwnedProject: TCWSHelpProject;
    FHooks: TList<THook>;
    FActivateId: Integer;
    FShownId: Integer;
    FSubscribed: Boolean;
    FBusy: Boolean;
    procedure SetActive(const AValue: Boolean);
    procedure SetProject(const AValue: TCWSHelpProject);
    procedure SetContentPath(const AValue: string);
    procedure SetResourceName(const AValue: string);
    procedure SetFormCaption(const AValue: string);
    procedure SetHomeTopic(const AValue: string);
    procedure SetTreeOptions(AValue: TCWSHelpTreeOptions);
    procedure TreeOptionsChange(Sender: TObject);
    procedure SetTexts(AValue: TCWSHelpTexts);
    procedure TextsChange(Sender: TObject);
    procedure SetStylePreset(const AValue: TCWSHelpStylePreset);
    procedure SetFormClass(const AValue: TCWSHelpFormClass);
    function ShowsProject: Boolean;
    function GetProject: TCWSHelpProject;
    procedure LoadProject;
    procedure ReleaseOwnedProject;
    procedure Activate;
    procedure Deactivate;
    procedure Reactivate;
    procedure ApplyCaption(AForm: TCWSHelpForm);
    procedure ApplyStyle(AForm: TCWSHelpForm);
    function PrepareForm: TCWSHelpForm;
    function ShowNoTopics: Boolean;
    procedure DisplayTopic(ATopic: TCWSHelpTopic; const AAnchor: string);
    procedure DisplayContents;
    function HookIndex(AForm: TCommonCustomForm): Integer;
    procedure FormMessage(const Sender: TObject; const M: TMessage);
    procedure FormKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure HandleHelpKey(AForm: TCommonCustomForm);
  protected
    procedure Loaded; override;
    procedure Notification(AComponent: TComponent; AOperation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Chains the manager's F1 handler into AForm.OnKeyDown (no-op when hooked).</summary>
    procedure HookForm(AForm: TCommonCustomForm);
    /// <summary>Restores the previous OnKeyDown of AForm.</summary>
    procedure UnhookForm(AForm: TCommonCustomForm);
    /// <summary>Shows the help window at the home topic (or keeps the current topic).
    /// Content without topics (a missing folder, for example) gives a page that says so,
    /// with True here and with False from the other ShowXxx methods.</summary>
    function ShowHelp: Boolean;
    /// <summary>Shows a topic: "id", "id#anchor", "topic:id#anchor" or a keyword.</summary>
    function ShowTopic(const ARef: string): Boolean;
    /// <summary>Topic that declares the help context.</summary>
    function ShowContext(AContext: Integer): Boolean;
    /// <summary>Opens the help window on the Search tab.</summary>
    function ShowSearch(const AText: string = ''): Boolean;
    /// <summary>F1 for AControl: nearest HelpContext / HelpKeyword up the
    /// parent chain, else ShowHelp. Returns False when nothing was shown.</summary>
    function ShowHelpFor(AControl: TFmxObject): Boolean;
    /// <summary>Hides the help window (when it exists).</summary>
    procedure HideHelp;
    /// <summary>The loaded project (external or owned) or nil while inactive.
    /// An external project is not owned; it overrides ResourceName / ContentPath.</summary>
    property Project: TCWSHelpProject read GetProject write SetProject;
    /// <summary>Fires after StylePreset was loaded into the help window (before it
    /// is first shown, and again when the preset or the project changes): apply
    /// own colours to AForm.Container here.</summary>
    property OnApplyStyle: TCWSHelpFormEvent read FOnApplyStyle write FOnApplyStyle;
    /// <summary>Class of the help window (default TCWSHelpForm): a descendant that
    /// overrides CreateNew can have another frame. A window of this manager that
    /// is already open is created again at the same place and topic, so do not
    /// change the class in an event of that window.</summary>
    property FormClass: TCWSHelpFormClass read FFormClass write SetFormClass;
  published
    /// <summary>Folder or .zip file with help.json and Markdown topics.</summary>
    property ContentPath: string read FContentPath write SetContentPath;
    /// <summary>RCDATA resource name of a zip archive (takes precedence over ContentPath).</summary>
    property ResourceName: string read FResourceName write SetResourceName;
    /// <summary>Caption of the help window; '' = title of the project, or
    /// Texts.WindowCaption when it has none.</summary>
    property FormCaption: string read FFormCaption write SetFormCaption;
    /// <summary>Topic id shown by ShowHelp; '' = home topic of the project.</summary>
    property HomeTopic: string read FHomeTopic write SetHomeTopic;
    /// <summary>Contents tree of the help window.</summary>
    property TreeOptions: TCWSHelpTreeOptions read FTreeOptions write SetTreeOptions;
    /// <summary>Language of the help window, and own texts.</summary>
    property Texts: TCWSHelpTexts read FTexts write SetTexts;
    /// <summary>Look of the help window (viewer style sheet preset; the
    /// window chrome follows it).</summary>
    property StylePreset: TCWSHelpStylePreset read FStylePreset write SetStylePreset default hspLight;
    /// <summary>Loads the project, registers it with the help system and hooks F1
    /// (runtime only). Can be True without any content set; the ShowXxx methods
    /// return False then.</summary>
    property Active: Boolean read FActive write SetActive default False;
    /// <summary>Open the help window on F1.</summary>
    property HandleF1: Boolean read FHandleF1 write FHandleF1 default True;
  end;

implementation

uses
  FMX.Platform;

var
  GHelpForm: TCWSHelpForm;

function SameMethod(const A, B: TMethod): Boolean;
begin
  Result := (A.Code = B.Code) and (A.Data = B.Data);
end;

{ TCWSHelpForm }

constructor TCWSHelpForm.Create(AOwner: TComponent);
begin
  CreateNew(AOwner); // there is no .fmx resource to load
end;

constructor TCWSHelpForm.CreateNew(AOwner: TComponent; Dummy: NativeInt);
begin
  inherited CreateNew(AOwner, Dummy);
  Position := TFormPosition.ScreenCenter;
  ClientWidth := 900;
  ClientHeight := 640;
  OnClose := FormClose;
  OnKeyDown := FormKeyDown;
  FContainer := TCWSHelpContainer.Create(Self);
  FContainer.Parent := Self;
  FContainer.Align := TAlignLayout.Client;
  FContainer.OnTextsChange := ContainerTextsChange;
  FDefaultCaption := FContainer.Texts.WindowCaption;
  Caption := FDefaultCaption;
end;

/// <summary>A caption the application has set stays.</summary>
procedure TCWSHelpForm.ContainerTextsChange(Sender: TObject);
var
  LCaption: string;
begin
  LCaption := FContainer.Texts.WindowCaption;
  if Caption = FDefaultCaption then
    Caption := LCaption;
  FDefaultCaption := LCaption;
end;

class function TCWSHelpForm.Instance: TCWSHelpForm;
begin
  if GHelpForm = nil then
    GHelpForm := TCWSHelpForm.CreateNew(nil);
  Result := GHelpForm;
end;

class function TCWSHelpForm.InstanceOf(AClass: TCWSHelpFormClass): TCWSHelpForm;
begin
  if (GHelpForm <> nil) and (GHelpForm.ClassType <> AClass) then
    ReleaseInstance;
  if GHelpForm = nil then
    GHelpForm := AClass.CreateNew(nil);
  Result := GHelpForm;
end;

class function TCWSHelpForm.HasInstance: Boolean;
begin
  Result := GHelpForm <> nil;
end;

class procedure TCWSHelpForm.ReleaseInstance;
var
  LForm: TCWSHelpForm;
begin
  LForm := GHelpForm;
  GHelpForm := nil;
  if LForm <> nil then
  begin
    LForm.FContainer.Project := nil;
    LForm.Free;
  end;
end;

procedure TCWSHelpForm.Display;
begin
  if WindowState = TWindowState.wsMinimized then
    WindowState := TWindowState.wsNormal;
  Show;
  BringToFront;
end;

procedure TCWSHelpForm.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  Action := TCloseAction.caHide;
end;

procedure TCWSHelpForm.FormKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if Key = vkEscape then
  begin
    Key := 0;
    Close;
  end;
end;

{ TCWSHelpManager }

constructor TCWSHelpManager.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FHooks := TList<THook>.Create;
  FHandleF1 := True;
  FFormClass := TCWSHelpForm;
  FTreeOptions := TCWSHelpTreeOptions.Create(Self);
  FTreeOptions.OnChange := TreeOptionsChange;
  FTexts := TCWSHelpTexts.Create(Self);
  FTexts.OnChange := TextsChange;
  FStylePreset := hspLight;
end;

destructor TCWSHelpManager.Destroy;
var
  LShowsProject: Boolean;
begin
  LShowsProject := ShowsProject;
  Deactivate;
  // not left to the finalization: FMX frees style objects through the main
  // thread queue, which is no longer processed then
  if LShowsProject then
    TCWSHelpForm.ReleaseInstance;
  FreeAndNil(FHooks);
  FTreeOptions.Free;
  FTexts.Free;
  inherited;
end;

procedure TCWSHelpManager.Loaded;
begin
  inherited;
  if FActive and not (csDesigning in ComponentState) then
  begin
    FActive := False;
    SetActive(True);
  end;
end;

procedure TCWSHelpManager.Notification(AComponent: TComponent; AOperation: TOperation);
var
  LIndex: Integer;
begin
  inherited;
  if (AOperation = opRemove) and (AComponent is TCommonCustomForm) and (FHooks <> nil) then
  begin
    LIndex := HookIndex(TCommonCustomForm(AComponent));
    if LIndex >= 0 then
      FHooks.Delete(LIndex);
  end;
end;

{ ---- properties ---- }

function TCWSHelpManager.GetProject: TCWSHelpProject;
begin
  if FExternalProject <> nil then
    Result := FExternalProject
  else
    Result := FOwnedProject;
end;

procedure TCWSHelpManager.SetProject(const AValue: TCWSHelpProject);
begin
  if AValue <> FExternalProject then
  begin
    if FActive and (ComponentState * [csLoading, csDesigning] = []) then
      Deactivate;
    FExternalProject := AValue;
    Reactivate;
  end;
end;

procedure TCWSHelpManager.SetContentPath(const AValue: string);
begin
  if AValue <> FContentPath then
  begin
    if FActive and (ComponentState * [csLoading, csDesigning] = []) then
      Deactivate;
    FContentPath := AValue;
    Reactivate;
  end;
end;

procedure TCWSHelpManager.SetResourceName(const AValue: string);
begin
  if AValue <> FResourceName then
  begin
    if FActive and (ComponentState * [csLoading, csDesigning] = []) then
      Deactivate;
    FResourceName := AValue;
    Reactivate;
  end;
end;

procedure TCWSHelpManager.Reactivate;
begin
  if FActive and (ComponentState * [csLoading, csDesigning] = []) then
    Activate;
end;

procedure TCWSHelpManager.SetFormCaption(const AValue: string);
begin
  FFormCaption := AValue;
  if FActive and TCWSHelpForm.HasInstance and not (csDesigning in ComponentState) then
    ApplyCaption(TCWSHelpForm.Instance);
end;

procedure TCWSHelpManager.SetTreeOptions(AValue: TCWSHelpTreeOptions);
begin
  FTreeOptions.Assign(AValue);
end;

procedure TCWSHelpManager.TreeOptionsChange(Sender: TObject);
begin
  if FActive and TCWSHelpForm.HasInstance and
    ([csDesigning, csDestroying] * ComponentState = []) then
    TCWSHelpForm.Instance.Container.TreeOptions := FTreeOptions;
end;

procedure TCWSHelpManager.SetTexts(AValue: TCWSHelpTexts);
begin
  FTexts.Assign(AValue);
end;

procedure TCWSHelpManager.TextsChange(Sender: TObject);
begin
  if not FActive or ([csDesigning, csDestroying] * ComponentState <> []) or not ShowsProject then
    Exit;
  TCWSHelpForm.Instance.Container.Texts := FTexts;
  ApplyCaption(TCWSHelpForm.Instance);
end;

procedure TCWSHelpManager.SetHomeTopic(const AValue: string);
begin
  FHomeTopic := AValue;
  if FActive and TCWSHelpForm.HasInstance and not (csDesigning in ComponentState) then
    TCWSHelpForm.Instance.Container.HomeTopic := AValue;
end;

procedure TCWSHelpManager.SetStylePreset(const AValue: TCWSHelpStylePreset);
begin
  FStylePreset := AValue;
  if FActive and TCWSHelpForm.HasInstance and not (csDesigning in ComponentState) then
    ApplyStyle(TCWSHelpForm.Instance);
end;

function TCWSHelpManager.ShowsProject: Boolean;
begin
  Result := TCWSHelpForm.HasInstance and (GetProject <> nil) and
    (TCWSHelpForm.Instance.Container.Project = GetProject);
end;

procedure TCWSHelpManager.SetFormClass(const AValue: TCWSHelpFormClass);
var
  LNew: TCWSHelpFormClass;
  LForm: TCWSHelpForm;
  LTopic: TCWSHelpTopic;
  LVisible: Boolean;
  LBounds: TRect;
begin
  LNew := AValue;
  if LNew = nil then
    LNew := TCWSHelpForm;
  if LNew = FFormClass then
    Exit;
  FFormClass := LNew;
  if (csDestroying in ComponentState) or not FActive or not ShowsProject then
    Exit;
  LForm := TCWSHelpForm.Instance;
  LVisible := LForm.Visible;
  LTopic := LForm.Container.Topic;
  LBounds := LForm.Bounds;
  TCWSHelpForm.ReleaseInstance;
  if LVisible then
  begin
    LForm := PrepareForm;
    LForm.Position := TFormPosition.Designed;
    LForm.Bounds := LBounds;
    LForm.Display;
    if LTopic <> nil then
      LForm.Container.GoTopic(LTopic);
  end;
end;

procedure TCWSHelpManager.SetActive(const AValue: Boolean);
begin
  if AValue = FActive then
    Exit;
  FActive := AValue;
  if (csDesigning in ComponentState) or (csLoading in ComponentState) then
    Exit;
  if AValue then
    try
      Activate;
    except
      FActive := False;
      raise;
    end
  else
    Deactivate;
end;

{ ---- project ---- }

procedure TCWSHelpManager.LoadProject;
begin
  ReleaseOwnedProject;
  if FExternalProject <> nil then
    Exit;
  if FResourceName <> '' then
  begin
    FOwnedProject := TCWSHelpProject.Create(TCWSHelpResourceSource.Create(FResourceName), True);
    try
      FOwnedProject.Load;
    except
      FreeAndNil(FOwnedProject);
      raise;
    end;
  end
  else if FContentPath <> '' then
    FOwnedProject := TCWSHelpProject.CreateFromPath(FContentPath);
end;

procedure TCWSHelpManager.ReleaseOwnedProject;
begin
  FreeAndNil(FOwnedProject);
end;

{ ---- activation ---- }

procedure TCWSHelpManager.Activate;
var
  LViewer: TCWSHelpSystemViewer;
  LIndex: Integer;
  LMessages: TMessageManager;
begin
  if FBusy or (csDesigning in ComponentState) then
    Exit;
  FBusy := True;
  try
    LoadProject;
    LViewer := CWSHelpRegisterViewer(GetProject,
      procedure(ATopic: TCWSHelpTopic; const AAnchor: string)
      begin
        DisplayTopic(ATopic, AAnchor);
      end);
    LViewer.OnShowTableOfContents :=
      procedure
      begin
        DisplayContents;
      end;
    LViewer.OnShowSearch :=
      procedure(const AText: string)
      begin
        ShowSearch(AText);
      end;
    LViewer.OnSoftShutDown :=
      procedure
      begin
        HideHelp;
      end;
    LViewer.OnShowNoTopics :=
      procedure
      begin
        ShowHelp;
      end;
    if not FSubscribed then
    begin
      LMessages := TMessageManager.DefaultManager;
      FActivateId := LMessages.SubscribeToMessage(TFormActivateMessage, FormMessage);
      FShownId := LMessages.SubscribeToMessage(TFormBeforeShownMessage, FormMessage);
      FSubscribed := True;
    end;
    if Owner is TCommonCustomForm then
      HookForm(TCommonCustomForm(Owner));
    for LIndex := 0 to Screen.FormCount - 1 do
      HookForm(Screen.Forms[LIndex]);
  finally
    FBusy := False;
  end;
end;

procedure TCWSHelpManager.Deactivate;
var
  LIndex: Integer;
  LForm: TCWSHelpForm;
begin
  if FSubscribed then
  begin
    TMessageManager.DefaultManager.Unsubscribe(TFormActivateMessage, FActivateId);
    TMessageManager.DefaultManager.Unsubscribe(TFormBeforeShownMessage, FShownId);
    FSubscribed := False;
    CWSHelpUnregisterViewer;
  end;
  if FHooks <> nil then
    for LIndex := FHooks.Count - 1 downto 0 do
      UnhookForm(FHooks[LIndex].Form);
  if ShowsProject then
  begin
    LForm := TCWSHelpForm.Instance;
    LForm.Hide;
    LForm.Container.Project := nil;
  end;
  ReleaseOwnedProject;
end;

procedure TCWSHelpManager.FormMessage(const Sender: TObject; const M: TMessage);
var
  LForm: TCommonCustomForm;
begin
  if not FActive then
    Exit;
  if M is TMessage<TCommonCustomForm> then
  begin
    LForm := TMessage<TCommonCustomForm>(M).Value;
    if LForm <> nil then
      HookForm(LForm);
  end;
end;

{ ---- key hook ---- }

function TCWSHelpManager.HookIndex(AForm: TCommonCustomForm): Integer;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FHooks.Count - 1 do
    if FHooks[LIndex].Form = AForm then
      Exit(LIndex);
  Result := -1;
end;

procedure TCWSHelpManager.HookForm(AForm: TCommonCustomForm);
var
  LIndex: Integer;
  LHook: THook;
  LOurs: TKeyEvent;
begin
  if (AForm = nil) or (AForm is TCWSHelpForm) or (csDestroying in AForm.ComponentState) then
    Exit;
  LOurs := FormKeyDown;
  LIndex := HookIndex(AForm);
  if LIndex >= 0 then
  begin
    // the application replaced the handler after we hooked: chain the new one
    if not SameMethod(TMethod(AForm.OnKeyDown), TMethod(LOurs)) then
    begin
      LHook := FHooks[LIndex];
      LHook.Previous := AForm.OnKeyDown;
      FHooks[LIndex] := LHook;
      AForm.OnKeyDown := LOurs;
    end;
    Exit;
  end;
  LHook.Form := AForm;
  LHook.Previous := AForm.OnKeyDown;
  FHooks.Add(LHook);
  AForm.OnKeyDown := LOurs;
  AForm.FreeNotification(Self);
end;

procedure TCWSHelpManager.UnhookForm(AForm: TCommonCustomForm);
var
  LIndex: Integer;
  LOurs: TKeyEvent;
begin
  LIndex := HookIndex(AForm);
  if LIndex < 0 then
    Exit;
  LOurs := FormKeyDown;
  if SameMethod(TMethod(AForm.OnKeyDown), TMethod(LOurs)) then
    AForm.OnKeyDown := FHooks[LIndex].Previous;
  AForm.RemoveFreeNotification(Self);
  FHooks.Delete(LIndex);
end;

procedure TCWSHelpManager.FormKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
var
  LIndex: Integer;
  LPrevious: TKeyEvent;
begin
  LIndex := HookIndex(TCommonCustomForm(Sender));
  if LIndex >= 0 then
  begin
    LPrevious := FHooks[LIndex].Previous;
    if Assigned(LPrevious) then
      LPrevious(Sender, Key, KeyChar, Shift);
  end;
  if FActive and FHandleF1 and (Key = vkF1) and (Shift * [ssCtrl, ssAlt, ssShift] = []) then
  begin
    Key := 0;
    KeyChar := #0;
    HandleHelpKey(TCommonCustomForm(Sender));
  end;
end;

procedure TCWSHelpManager.HandleHelpKey(AForm: TCommonCustomForm);
var
  LFocused: TFmxObject;
begin
  LFocused := nil;
  if AForm.Focused <> nil then
    LFocused := AForm.Focused.GetObject;
  ShowHelpFor(LFocused);
end;

function TCWSHelpManager.ShowHelpFor(AControl: TFmxObject): Boolean;
var
  LObject: TFmxObject;
  LStyled: TStyledControl;
begin
  LObject := AControl;
  while LObject <> nil do
  begin
    if LObject is TStyledControl then
    begin
      LStyled := TStyledControl(LObject);
      if (LStyled.HelpType = htKeyword) and (LStyled.HelpKeyword <> '') then
      begin
        if CWSHelpShowKeyword(LStyled.HelpKeyword) then
          Exit(True);
      end
      else if LStyled.HelpContext <> 0 then
      begin
        if CWSHelpShowContext(LStyled.HelpContext) then
          Exit(True);
      end
      else if LStyled.HelpKeyword <> '' then
      begin
        if CWSHelpShowKeyword(LStyled.HelpKeyword) then
          Exit(True);
      end;
    end;
    LObject := LObject.Parent;
  end;
  Result := ShowHelp;
end;

{ ---- showing ---- }

procedure TCWSHelpManager.ApplyCaption(AForm: TCWSHelpForm);
begin
  if FFormCaption <> '' then
    AForm.Caption := FFormCaption
  else if (GetProject <> nil) and (GetProject.Title <> '') then
    AForm.Caption := GetProject.Title
  else
    AForm.Caption := FTexts.WindowCaption;
end;

procedure TCWSHelpManager.ApplyStyle(AForm: TCWSHelpForm);
begin
  AForm.Container.Viewer.StyleSheet.LoadPreset(FStylePreset);
  if Assigned(FOnApplyStyle) then
    FOnApplyStyle(Self, AForm);
end;

function TCWSHelpManager.PrepareForm: TCWSHelpForm;
var
  LFresh: Boolean;
begin
  Result := nil;
  if (GetProject = nil) or not FActive then
    Exit;
  LFresh := not TCWSHelpForm.HasInstance or
    (TCWSHelpForm.Instance.ClassType <> FFormClass);
  Result := TCWSHelpForm.InstanceOf(FFormClass);
  Result.Container.HomeTopic := FHomeTopic;
  if LFresh or (Result.Container.Project <> GetProject) then
  begin
    Result.Container.TreeOptions := FTreeOptions;
    Result.Container.Texts := FTexts;
    ApplyStyle(Result);
    Result.Container.Project := GetProject;
  end;
  ApplyCaption(Result);
end;

/// <summary>Content without any topic: shows the page of the container about it, for
/// every request. False when there are topics or no content is set at all.</summary>
function TCWSHelpManager.ShowNoTopics: Boolean;
begin
  Result := FActive and (GetProject <> nil) and (GetProject.Home = nil);
  if Result then
    ShowHelp;
end;

procedure TCWSHelpManager.DisplayTopic(ATopic: TCWSHelpTopic; const AAnchor: string);
var
  LForm: TCWSHelpForm;
begin
  LForm := PrepareForm;
  if (LForm = nil) or (ATopic = nil) then
    Exit;
  LForm.Display;
  LForm.Container.GoTopic(ATopic, AAnchor);
  LForm.Container.ShowContentsTab;
end;

procedure TCWSHelpManager.DisplayContents;
var
  LForm: TCWSHelpForm;
begin
  LForm := PrepareForm;
  if LForm = nil then
    Exit;
  LForm.Display;
  LForm.Container.GoHome;
  LForm.Container.ShowContentsTab;
end;

function TCWSHelpManager.ShowHelp: Boolean;
var
  LForm: TCWSHelpForm;
begin
  LForm := PrepareForm;
  Result := LForm <> nil;
  if Result then
  begin
    LForm.Display;
    if LForm.Container.Topic = nil then
      LForm.Container.GoHome;
  end;
end;

function TCWSHelpManager.ShowTopic(const ARef: string): Boolean;
var
  LTopic: TCWSHelpTopic;
  LTopics: TArray<TCWSHelpTopic>;
  LAnchor: string;
begin
  Result := False;
  if (GetProject = nil) or not FActive or ShowNoTopics then
    Exit;
  if not GetProject.ResolveTopicRef(ARef, LTopic, LAnchor) then
  begin
    LTopics := GetProject.FindByKeyword(ARef);
    if Length(LTopics) = 0 then
      Exit;
    LTopic := LTopics[0];
    LAnchor := '';
  end;
  DisplayTopic(LTopic, LAnchor);
  Result := True;
end;

function TCWSHelpManager.ShowContext(AContext: Integer): Boolean;
var
  LTopic: TCWSHelpTopic;
begin
  Result := False;
  if (GetProject = nil) or not FActive or ShowNoTopics then
    Exit;
  LTopic := GetProject.FindByContext(AContext);
  Result := LTopic <> nil;
  if Result then
    DisplayTopic(LTopic, '');
end;

function TCWSHelpManager.ShowSearch(const AText: string): Boolean;
var
  LForm: TCWSHelpForm;
begin
  if ShowNoTopics then
    Exit(False);
  LForm := PrepareForm;
  Result := LForm <> nil;
  if Result then
  begin
    LForm.Display;
    if LForm.Container.Topic = nil then
      LForm.Container.GoHome;
    LForm.Container.ShowSearchTab(AText);
  end;
end;

procedure TCWSHelpManager.HideHelp;
begin
  if TCWSHelpForm.HasInstance then
    TCWSHelpForm.Instance.Hide;
end;

initialization

finalization
  TCWSHelpForm.ReleaseInstance;

end.
