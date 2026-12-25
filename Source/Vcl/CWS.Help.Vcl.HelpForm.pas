unit CWS.Help.Vcl.HelpForm;

{ F1 / help-system integration for VCL applications.

    TCWSHelpForm     non-modal help window hosting a TCWSHelpContainer
                     (singleton, size and position are remembered in memory)
    TCWSHelpManager  non-visual component: loads a help project and registers
                     it with the RTL help system (System.HelpIntfs), so
                     Application.HelpContext / HelpKeyword / HelpJump and F1 on
                     controls with HelpContext / HelpKeyword open TCWSHelpForm
                     at the right topic.

  Drop a TCWSHelpManager on the main form, set ContentPath (folder or .zip)
  or ResourceName and Active = True; give controls a HelpContext (declared in
  the "contexts" of help.json topics) and press F1. An application can show a
  window class of its own (TCWSHelpManager.FormClass). }

interface

uses
  System.SysUtils, System.Classes, System.Types, System.UITypes,
  Winapi.Windows, Winapi.Messages,
  Vcl.Controls, Vcl.Forms,
  CWS.Help.Core.Style, CWS.Help.Core.Project, CWS.Help.Core.HelpSystem, CWS.Help.Core.Viewer,
  CWS.Help.Core.Texts, CWS.Help.Vcl.Viewer, CWS.Help.Vcl.Container;

type
  TCWSHelpForm = class;
  TCWSHelpFormClass = class of TCWSHelpForm;

  /// <summary>Help window with a TCWSHelpContainer. Use Instance to get the
  /// shared window; free it with ReleaseInstance (done in finalization).</summary>
  TCWSHelpForm = class(TForm)
  private class var
    FInstance: TCWSHelpForm;
    FSavedBounds: TRect;
    FHasBounds: Boolean;
  private
    FContainer: TCWSHelpContainer;
    FDefaultCaption: string;
    procedure ContainerTextsChange(Sender: TObject);
    procedure RememberBounds;
  protected
    procedure DoClose(var Action: TCloseAction); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>The single help window (created on first use, owned by
    /// Application).</summary>
    class function Instance: TCWSHelpForm;
    /// <summary>The shared help window as an object of exactly AClass: a window of
    /// another class is freed and created again.</summary>
    class function InstanceOf(AClass: TCWSHelpFormClass): TCWSHelpForm;
    class function HasInstance: Boolean;
    /// <summary>Frees the singleton (safe when none exists).</summary>
    class procedure ReleaseInstance;
    /// <summary>Shows the window (restores / activates it when already open).</summary>
    procedure Display;
    property Container: TCWSHelpContainer read FContainer;
  end;

  /// <summary>Event about the help window of a manager.</summary>
  TCWSHelpFormEvent = procedure(Sender: TObject; AForm: TCWSHelpForm) of object;

  TCWSHelpManager = class(TComponent)
  private class var
    FActiveManager: TCWSHelpManager;
  private
    FContentPath: string;
    FResourceName: string;
    FFormCaption: string;
    FHomeTopic: string;
    FTreeOptions: TCWSHelpTreeOptions;
    FTexts: TCWSHelpTexts;
    FStylePreset: TCWSHelpStylePreset;
    FFollowVclStyle: Boolean;
    FOnApplyStyle: TCWSHelpFormEvent;
    FFormClass: TCWSHelpFormClass;
    FActive: Boolean;
    FExternalProject: TCWSHelpProject;
    FOwnedProject: TCWSHelpProject;
    function GetProject: TCWSHelpProject;
    procedure SetProject(AValue: TCWSHelpProject);
    procedure SetContentPath(const AValue: string);
    procedure SetResourceName(const AValue: string);
    procedure SetFormCaption(const AValue: string);
    procedure SetHomeTopic(const AValue: string);
    procedure SetTreeOptions(AValue: TCWSHelpTreeOptions);
    procedure TreeOptionsChange(Sender: TObject);
    procedure SetTexts(AValue: TCWSHelpTexts);
    procedure TextsChange(Sender: TObject);
    procedure SetStylePreset(AValue: TCWSHelpStylePreset);
    procedure SetFollowVclStyle(AValue: Boolean);
    procedure SetFormClass(AValue: TCWSHelpFormClass);
    procedure SetActive(AValue: Boolean);
    function ShowsProject: Boolean;
    procedure Activate;
    procedure Deactivate;
    procedure Reactivate;
    procedure LoadProject;
    procedure ReleaseOwnedProject;
    procedure ApplyCaption(AForm: TCWSHelpForm);
    procedure ApplyStyle(AForm: TCWSHelpForm);
    function PrepareForm: TCWSHelpForm;
    function ShowNoTopics: Boolean;
    procedure DisplayTopic(ATopic: TCWSHelpTopic; const AAnchor: string);
    procedure DisplayContents;
  protected
    procedure Loaded; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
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
    /// parent chain, else ShowHelp. Returns False when nothing was shown. (The
    /// VCL routes the F1 key itself; use this for help buttons.)</summary>
    function ShowHelpFor(AControl: TControl): Boolean;
    /// <summary>Hides the help window (when it exists).</summary>
    procedure HideHelp;
    /// <summary>The loaded project (external or owned) or nil while inactive.</summary>
    property Project: TCWSHelpProject read GetProject write SetProject;
    /// <summary>Fires after StylePreset or the colours of the VCL style were loaded
    /// into the help window (each time before it is shown and when one of them
    /// changes): apply own colours to AForm.Container here.</summary>
    property OnApplyStyle: TCWSHelpFormEvent read FOnApplyStyle write FOnApplyStyle;
    /// <summary>Class of the help window (default TCWSHelpForm): a descendant that
    /// overrides Create can have another frame. A window of this manager that is
    /// already open is created again at the same place and topic, so do not change
    /// the class in an event of that window.</summary>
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
    /// <summary>Look of the help window (style sheet preset of the viewer).</summary>
    property StylePreset: TCWSHelpStylePreset read FStylePreset write SetStylePreset default hspLight;
    /// <summary>The viewer follows the active VCL style; overrides StylePreset.</summary>
    property FollowVclStyle: Boolean read FFollowVclStyle write SetFollowVclStyle default False;
    /// <summary>Loads the project and registers it with the help system. Can be
    /// True without any content set; the ShowXxx methods return False then.</summary>
    property Active: Boolean read FActive write SetActive default False;
  end;

implementation

uses
  System.IOUtils,
  CWS.Help.Core.Content;

{ TCWSHelpForm }

constructor TCWSHelpForm.Create(AOwner: TComponent);
begin
  CreateNew(AOwner);
  BorderStyle := bsSizeable;
  KeyPreview := True;
  Position := poDesigned;
  if FHasBounds then
    SetBounds(FSavedBounds.Left, FSavedBounds.Top, FSavedBounds.Width, FSavedBounds.Height)
  else
  begin
    SetBounds(0, 0, 960, 680);
    Position := poMainFormCenter;
  end;
  FContainer := TCWSHelpContainer.Create(Self);
  FContainer.Name := 'HelpContainer';
  FContainer.Parent := Self;
  FContainer.Align := alClient;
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

destructor TCWSHelpForm.Destroy;
begin
  if FInstance = Self then
    FInstance := nil;
  inherited;
end;

class function TCWSHelpForm.Instance: TCWSHelpForm;
begin
  if FInstance = nil then
    FInstance := TCWSHelpForm.Create(Application);
  Result := FInstance;
end;

class function TCWSHelpForm.InstanceOf(AClass: TCWSHelpFormClass): TCWSHelpForm;
begin
  if (FInstance <> nil) and (FInstance.ClassType <> AClass) then
    ReleaseInstance;
  if FInstance = nil then
    FInstance := AClass.Create(Application);
  Result := FInstance;
end;

class function TCWSHelpForm.HasInstance: Boolean;
begin
  Result := FInstance <> nil;
end;

class procedure TCWSHelpForm.ReleaseInstance;
begin
  if FInstance <> nil then
    FInstance.Free;
  FInstance := nil;
end;

procedure TCWSHelpForm.Display;
begin
  if WindowState = wsMinimized then
    WindowState := wsNormal;
  Show;
  BringToFront;
end;

procedure TCWSHelpForm.RememberBounds;
begin
  if WindowState = wsNormal then
  begin
    FSavedBounds := BoundsRect;
    FHasBounds := True;
  end;
end;

procedure TCWSHelpForm.DoClose(var Action: TCloseAction);
begin
  RememberBounds;
  inherited DoClose(Action);
  Action := caHide;
end;

procedure TCWSHelpForm.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  if (Key = VK_ESCAPE) and (Shift = []) then
  begin
    Key := 0;
    Close;
  end;
end;

{ TCWSHelpManager }

constructor TCWSHelpManager.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FFormClass := TCWSHelpForm;
  FTreeOptions := TCWSHelpTreeOptions.Create(Self);
  FTreeOptions.OnChange := TreeOptionsChange;
  FTexts := TCWSHelpTexts.Create(Self);
  FTexts.OnChange := TextsChange;
end;

destructor TCWSHelpManager.Destroy;
begin
  Deactivate;
  ReleaseOwnedProject;
  FTreeOptions.Free;
  FTexts.Free;
  inherited;
end;

procedure TCWSHelpManager.Loaded;
begin
  inherited Loaded;
  if FActive and not (csDesigning in ComponentState) then
  begin
    FActive := False;
    SetActive(True);
  end;
end;

function TCWSHelpManager.GetProject: TCWSHelpProject;
begin
  if FExternalProject <> nil then
    Result := FExternalProject
  else
    Result := FOwnedProject;
end;

procedure TCWSHelpManager.SetProject(AValue: TCWSHelpProject);
begin
  if FExternalProject <> AValue then
  begin
    if FActive and not (csDesigning in ComponentState) then
      Deactivate;
    FExternalProject := AValue;
    Reactivate;
  end;
end;

procedure TCWSHelpManager.Reactivate;
begin
  if FActive and not (csLoading in ComponentState) and not (csDesigning in ComponentState) then
    Activate;
end;

procedure TCWSHelpManager.SetContentPath(const AValue: string);
begin
  if FContentPath <> AValue then
  begin
    if FActive and not (csDesigning in ComponentState) and not (csLoading in ComponentState) then
      Deactivate;
    FContentPath := AValue;
    Reactivate;
  end;
end;

procedure TCWSHelpManager.SetResourceName(const AValue: string);
begin
  if FResourceName <> AValue then
  begin
    if FActive and not (csDesigning in ComponentState) and not (csLoading in ComponentState) then
      Deactivate;
    FResourceName := AValue;
    Reactivate;
  end;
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

procedure TCWSHelpManager.SetStylePreset(AValue: TCWSHelpStylePreset);
begin
  FStylePreset := AValue;
  if FActive and TCWSHelpForm.HasInstance and not (csDesigning in ComponentState) then
    ApplyStyle(TCWSHelpForm.Instance);
end;

procedure TCWSHelpManager.SetFollowVclStyle(AValue: Boolean);
begin
  FFollowVclStyle := AValue;
  if FActive and TCWSHelpForm.HasInstance and not (csDesigning in ComponentState) then
    ApplyStyle(TCWSHelpForm.Instance);
end;

function TCWSHelpManager.ShowsProject: Boolean;
begin
  Result := TCWSHelpForm.HasInstance and (GetProject <> nil) and
    (TCWSHelpForm.Instance.Container.Project = GetProject);
end;

procedure TCWSHelpManager.SetFormClass(AValue: TCWSHelpFormClass);
var
  LForm: TCWSHelpForm;
  LTopic: TCWSHelpTopic;
  LVisible: Boolean;
  LBounds: TRect;
begin
  if AValue = nil then
    AValue := TCWSHelpForm;
  if AValue = FFormClass then
    Exit;
  FFormClass := AValue;
  if (csDestroying in ComponentState) or not FActive or not ShowsProject then
    Exit;
  LForm := TCWSHelpForm.Instance;
  LVisible := LForm.Visible;
  LTopic := LForm.Container.Topic;
  LBounds := LForm.BoundsRect;
  TCWSHelpForm.ReleaseInstance;
  if LVisible then
  begin
    LForm := PrepareForm;
    LForm.Position := poDesigned;
    LForm.BoundsRect := LBounds;
    LForm.Display;
    if LTopic <> nil then
      LForm.Container.GoTopic(LTopic);
  end;
end;

procedure TCWSHelpManager.SetActive(AValue: Boolean);
begin
  if csLoading in ComponentState then
  begin
    FActive := AValue;
    Exit;
  end;
  if csDesigning in ComponentState then
  begin
    FActive := AValue;
    Exit;
  end;
  if AValue = FActive then
    Exit;
  if AValue then
  begin
    FActive := True;
    try
      Activate;
    except
      FActive := False;
      raise;
    end;
  end
  else
  begin
    Deactivate;
    FActive := False;
  end;
end;

procedure TCWSHelpManager.ReleaseOwnedProject;
begin
  FreeAndNil(FOwnedProject);
end;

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

procedure TCWSHelpManager.Activate;
var
  LViewer: TCWSHelpSystemViewer;
  LSelf: TCWSHelpManager;
begin
  if (FActiveManager <> nil) and (FActiveManager <> Self) then
    FActiveManager.Deactivate;
  LoadProject;
  LSelf := Self;
  LViewer := CWSHelpRegisterViewer(GetProject,
    procedure(ATopic: TCWSHelpTopic; const AAnchor: string)
    begin
      LSelf.DisplayTopic(ATopic, AAnchor);
    end);
  LViewer.OnShowTableOfContents :=
    procedure
    begin
      LSelf.DisplayContents;
    end;
  LViewer.OnShowSearch :=
    procedure(const AText: string)
    begin
      LSelf.ShowSearch(AText);
    end;
  LViewer.OnSoftShutDown :=
    procedure
    begin
      LSelf.HideHelp;
    end;
  LViewer.OnShowNoTopics :=
    procedure
    begin
      LSelf.ShowHelp;
    end;
  FActiveManager := Self;
end;

procedure TCWSHelpManager.Deactivate;
var
  LForm: TCWSHelpForm;
begin
  if FActiveManager = Self then
  begin
    CWSHelpUnregisterViewer;
    FActiveManager := nil;
  end;
  if ShowsProject then
  begin
    LForm := TCWSHelpForm.Instance;
    LForm.Hide;
    LForm.Container.Project := nil;
  end;
  ReleaseOwnedProject;
end;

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
  AForm.Container.Viewer.FollowVclStyle := FFollowVclStyle;
  if not FFollowVclStyle then
    AForm.Container.Viewer.StyleSheet.LoadPreset(FStylePreset);
  if Assigned(FOnApplyStyle) then
    FOnApplyStyle(Self, AForm);
end;

function TCWSHelpManager.PrepareForm: TCWSHelpForm;
begin
  Result := nil;
  if (GetProject = nil) or not FActive then
    Exit;
  Result := TCWSHelpForm.InstanceOf(FFormClass);
  Result.Container.TreeOptions := FTreeOptions;
  Result.Container.Texts := FTexts;
  ApplyCaption(Result);
  ApplyStyle(Result);
  Result.Container.HomeTopic := FHomeTopic;
  if Result.Container.Project <> GetProject then
    Result.Container.Project := GetProject;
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
  LForm.Container.GoTopic(ATopic, AAnchor);
  LForm.Container.ShowContentsTab;
  LForm.Display;
end;

procedure TCWSHelpManager.DisplayContents;
var
  LForm: TCWSHelpForm;
begin
  LForm := PrepareForm;
  if LForm = nil then
    Exit;
  LForm.Container.GoHome;
  LForm.Container.ShowContentsTab;
  LForm.Display;
end;

function TCWSHelpManager.ShowHelp: Boolean;
var
  LForm: TCWSHelpForm;
begin
  LForm := PrepareForm;
  Result := LForm <> nil;
  if Result then
  begin
    if LForm.Container.Topic = nil then
      LForm.Container.GoHome;
    LForm.Display;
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
    if LForm.Container.Topic = nil then
      LForm.Container.GoHome;
    LForm.Display;
    LForm.Container.ShowSearchTab(AText);
  end;
end;

function TCWSHelpManager.ShowHelpFor(AControl: TControl): Boolean;
var
  LControl: TControl;
begin
  LControl := AControl;
  while LControl <> nil do
  begin
    if (LControl.HelpContext <> 0) and
      ((LControl.HelpType = htContext) or (LControl.HelpKeyword = '')) then
    begin
      if ShowContext(LControl.HelpContext) then
        Exit(True);
    end
    else if LControl.HelpKeyword <> '' then
    begin
      if CWSHelpShowKeyword(LControl.HelpKeyword) then
        Exit(True);
    end;
    LControl := LControl.Parent;
  end;
  Result := ShowHelp;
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
