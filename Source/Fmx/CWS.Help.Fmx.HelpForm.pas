unit CWS.Help.Fmx.HelpForm;

{ F1 / help window integration for FMX.

  TCWSHelpForm    - non-modal form hosting a TCWSHelpContainer. Built in code
                    (no .fmx file); one shared instance (TCWSHelpForm.Instance).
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
  CWS.Help.Fmx.Container;

type
  /// <summary>Help window with a TCWSHelpContainer. Use Instance to get the
  /// shared window; Release it with ReleaseInstance (done by the manager).</summary>
  TCWSHelpForm = class(TForm)
  private
    FContainer: TCWSHelpContainer;
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
  public
    constructor CreateNew(AOwner: TComponent; Dummy: NativeInt = 0); override;
    /// <summary>The shared help window (created on first use).</summary>
    class function Instance: TCWSHelpForm; static;
    class function HasInstance: Boolean; static;
    class procedure ReleaseInstance; static;
    /// <summary>Shows the window (restores / activates it when already open).</summary>
    procedure Display;
    property Container: TCWSHelpContainer read FContainer;
  end;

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
    FStylePreset: TCWSHelpStylePreset;
    FActive: Boolean;
    FHandleF1: Boolean;
    FProject: TCWSHelpProject;
    FOwnProject: TCWSHelpProject;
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
    procedure SetStylePreset(const AValue: TCWSHelpStylePreset);
    function GetProject: TCWSHelpProject;
    procedure LoadOwnProject;
    procedure FreeOwnProject;
    procedure Activate;
    procedure Deactivate;
    procedure ApplyToForm(AForm: TCWSHelpForm);
    function EnsureForm: TCWSHelpForm;
    procedure DoShowTopic(ATopic: TCWSHelpTopic; const AAnchor: string);
    procedure DoShowContents;
    procedure DoShowSearch(const AText: string);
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
    /// <summary>Shows the help window at the home topic.</summary>
    procedure ShowHelp;
    /// <summary>Shows a topic: "id", "id#anchor", "topic:id#anchor" or a keyword.</summary>
    function ShowTopic(const ARef: string): Boolean;
    function ShowContext(AContext: THelpContext): Boolean;
    /// <summary>Shows the help window on the Search tab.</summary>
    procedure ShowSearch(const AText: string = '');
    /// <summary>F1 for AControl: nearest HelpContext / HelpKeyword up the
    /// parent chain, else the home topic. Returns False when nothing was shown.</summary>
    function ShowHelpFor(AControl: TFmxObject): Boolean;
    /// <summary>External project (not owned); overrides ContentPath / ResourceName.</summary>
    property Project: TCWSHelpProject read GetProject write SetProject;
  published
    /// <summary>Folder or .zip with the help content (project owned by the manager).</summary>
    property ContentPath: string read FContentPath write SetContentPath;
    /// <summary>RCDATA resource holding the help content as a zip.</summary>
    property ResourceName: string read FResourceName write SetResourceName;
    property FormCaption: string read FFormCaption write SetFormCaption;
    property HomeTopic: string read FHomeTopic write SetHomeTopic;
    /// <summary>Look of the help window (viewer style sheet preset; the
    /// window chrome follows it).</summary>
    property StylePreset: TCWSHelpStylePreset read FStylePreset write SetStylePreset default hspLight;
    /// <summary>Registers the help system viewer and hooks F1 (runtime only).</summary>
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

constructor TCWSHelpForm.CreateNew(AOwner: TComponent; Dummy: NativeInt);
begin
  inherited CreateNew(AOwner, Dummy);
  Caption := 'Help';
  Position := TFormPosition.ScreenCenter;
  ClientWidth := 900;
  ClientHeight := 640;
  OnClose := FormClose;
  OnKeyDown := FormKeyDown;
  FContainer := TCWSHelpContainer.Create(Self);
  FContainer.Parent := Self;
  FContainer.Align := TAlignLayout.Client;
end;

class function TCWSHelpForm.Instance: TCWSHelpForm;
begin
  if GHelpForm = nil then
    GHelpForm := TCWSHelpForm.CreateNew(nil);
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
  FStylePreset := hspLight;
  FFormCaption := 'Help';
end;

destructor TCWSHelpManager.Destroy;
begin
  Deactivate;
  FHooks.Free;
  if TCWSHelpForm.HasInstance and (TCWSHelpForm.Instance.Container.Project <> nil) and
     ((TCWSHelpForm.Instance.Container.Project = FOwnProject) or
      (TCWSHelpForm.Instance.Container.Project = FProject)) then
    TCWSHelpForm.ReleaseInstance;
  FreeOwnProject;
  inherited;
end;

procedure TCWSHelpManager.Loaded;
begin
  inherited;
  if FActive and not (csDesigning in ComponentState) then
    Activate;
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
  if FProject <> nil then
    Result := FProject
  else
  begin
    if (FOwnProject = nil) and not (csDesigning in ComponentState) and
       ((FContentPath <> '') or (FResourceName <> '')) then
      LoadOwnProject;
    Result := FOwnProject;
  end;
end;

procedure TCWSHelpManager.SetProject(const AValue: TCWSHelpProject);
begin
  if AValue = FProject then
    Exit;
  if TCWSHelpForm.HasInstance and (FProject <> nil) and
     (TCWSHelpForm.Instance.Container.Project = FProject) then
    TCWSHelpForm.Instance.Container.Project := nil;
  if FActive then
    Deactivate;
  FProject := AValue;
  if FActive and not (csLoading in ComponentState) then
    Activate;
end;

procedure TCWSHelpManager.SetContentPath(const AValue: string);
begin
  if AValue = FContentPath then
    Exit;
  FContentPath := AValue;
  if FActive and not (csLoading in ComponentState) then
  begin
    Deactivate;
    FreeOwnProject;
    Activate;
  end
  else
    FreeOwnProject;
end;

procedure TCWSHelpManager.SetResourceName(const AValue: string);
begin
  if AValue = FResourceName then
    Exit;
  FResourceName := AValue;
  if FActive and not (csLoading in ComponentState) then
  begin
    Deactivate;
    FreeOwnProject;
    Activate;
  end
  else
    FreeOwnProject;
end;

procedure TCWSHelpManager.SetFormCaption(const AValue: string);
begin
  FFormCaption := AValue;
  if TCWSHelpForm.HasInstance then
    TCWSHelpForm.Instance.Caption := AValue;
end;

procedure TCWSHelpManager.SetHomeTopic(const AValue: string);
begin
  FHomeTopic := AValue;
  if TCWSHelpForm.HasInstance then
    TCWSHelpForm.Instance.Container.HomeTopic := AValue;
end;

procedure TCWSHelpManager.SetStylePreset(const AValue: TCWSHelpStylePreset);
begin
  FStylePreset := AValue;
  if TCWSHelpForm.HasInstance then
    TCWSHelpForm.Instance.Container.Viewer.StyleSheet.LoadPreset(AValue);
end;

procedure TCWSHelpManager.SetActive(const AValue: Boolean);
begin
  if AValue = FActive then
    Exit;
  FActive := AValue;
  if (csDesigning in ComponentState) or (csLoading in ComponentState) then
    Exit;
  if AValue then
    Activate
  else
    Deactivate;
end;

{ ---- project ---- }

procedure TCWSHelpManager.LoadOwnProject;
begin
  FreeOwnProject;
  if FContentPath <> '' then
    FOwnProject := TCWSHelpProject.CreateFromPath(FContentPath)
  else if FResourceName <> '' then
  begin
    FOwnProject := TCWSHelpProject.Create(TCWSHelpResourceSource.Create(FResourceName), True);
    try
      FOwnProject.Load;
    except
      FreeAndNil(FOwnProject);
      raise;
    end;
  end;
end;

procedure TCWSHelpManager.FreeOwnProject;
begin
  if FOwnProject = nil then
    Exit;
  if TCWSHelpForm.HasInstance and (TCWSHelpForm.Instance.Container.Project = FOwnProject) then
    TCWSHelpForm.Instance.Container.Project := nil;
  FreeAndNil(FOwnProject);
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
    LViewer := CWSHelpRegisterViewer(Project,
      procedure(ATopic: TCWSHelpTopic; const AAnchor: string)
      begin
        DoShowTopic(ATopic, AAnchor);
      end);
    LViewer.OnShowTableOfContents :=
      procedure
      begin
        DoShowContents;
      end;
    LViewer.OnShowSearch :=
      procedure(const AText: string)
      begin
        DoShowSearch(AText);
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
begin
  if FSubscribed then
  begin
    TMessageManager.DefaultManager.Unsubscribe(TFormActivateMessage, FActivateId);
    TMessageManager.DefaultManager.Unsubscribe(TFormBeforeShownMessage, FShownId);
    FSubscribed := False;
  end;
  if FHooks <> nil then
    for LIndex := FHooks.Count - 1 downto 0 do
      UnhookForm(FHooks[LIndex].Form);
  if CWSHelpGlobalViewer <> nil then
    CWSHelpUnregisterViewer;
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
  if not ShowHelpFor(LFocused) then
    ShowHelp;
end;

function TCWSHelpManager.ShowHelpFor(AControl: TFmxObject): Boolean;
var
  LObject: TFmxObject;
  LStyled: TStyledControl;
begin
  Result := False;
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
end;

{ ---- showing ---- }

procedure TCWSHelpManager.ApplyToForm(AForm: TCWSHelpForm);
begin
  AForm.Caption := FFormCaption;
  AForm.Container.HomeTopic := FHomeTopic;
  if AForm.Container.Project <> Project then
    AForm.Container.Project := Project;
  AForm.Container.Viewer.StyleSheet.LoadPreset(FStylePreset);
end;

function TCWSHelpManager.EnsureForm: TCWSHelpForm;
var
  LFresh: Boolean;
begin
  LFresh := not TCWSHelpForm.HasInstance;
  Result := TCWSHelpForm.Instance;
  if LFresh or (Result.Container.Project <> Project) then
    ApplyToForm(Result);
end;

procedure TCWSHelpManager.DoShowTopic(ATopic: TCWSHelpTopic; const AAnchor: string);
var
  LForm: TCWSHelpForm;
begin
  if ATopic = nil then
    Exit;
  LForm := EnsureForm;
  LForm.Display;
  LForm.Container.NavigateToTopic(ATopic, AAnchor);
end;

procedure TCWSHelpManager.DoShowContents;
begin
  ShowHelp;
end;

procedure TCWSHelpManager.DoShowSearch(const AText: string);
begin
  ShowSearch(AText);
end;

procedure TCWSHelpManager.ShowHelp;
var
  LForm: TCWSHelpForm;
begin
  LForm := EnsureForm;
  LForm.Display;
  LForm.Container.ShowContents;
  if LForm.Container.Topic = nil then
    LForm.Container.GoHome;
end;

function TCWSHelpManager.ShowTopic(const ARef: string): Boolean;
var
  LTopic: TCWSHelpTopic;
  LAnchor: string;
  LProject: TCWSHelpProject;
  LTopics: TArray<TCWSHelpTopic>;
begin
  Result := False;
  LProject := Project;
  if LProject = nil then
    Exit;
  if LProject.ResolveTopicRef(ARef, LTopic, LAnchor) then
  begin
    DoShowTopic(LTopic, LAnchor);
    Exit(True);
  end;
  LTopics := LProject.FindByKeyword(ARef);
  if Length(LTopics) > 0 then
  begin
    DoShowTopic(LTopics[0], '');
    Result := True;
  end;
end;

function TCWSHelpManager.ShowContext(AContext: THelpContext): Boolean;
var
  LTopic: TCWSHelpTopic;
begin
  Result := False;
  if Project = nil then
    Exit;
  LTopic := Project.FindByContext(AContext);
  if LTopic <> nil then
  begin
    DoShowTopic(LTopic, '');
    Result := True;
  end;
end;

procedure TCWSHelpManager.ShowSearch(const AText: string);
var
  LForm: TCWSHelpForm;
begin
  LForm := EnsureForm;
  LForm.Display;
  if LForm.Container.Topic = nil then
    LForm.Container.GoHome;
  LForm.Container.ShowSearch(AText);
end;

initialization

finalization
  TCWSHelpForm.ReleaseInstance;

end.
