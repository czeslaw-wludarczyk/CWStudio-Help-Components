unit CWS.Help.Core.HelpSystem;

{ Integration with the RTL help system (System.HelpIntfs). RTL only.

  TCWSHelpSystemViewer implements ICustomHelpViewer, IExtendedHelpViewer and
  IExtendedHelpViewer2 and maps help requests to topics of a TCWSHelpProject:

    ShowContextHelp(Ctx)    -> topic with "contexts" containing Ctx
    ShowHelp(Keyword)       -> topics with the keyword, else a topic reference
    ShowTopicHelp(Ref)      -> topic reference "id", "id#anchor", "topic:id#anchor"
    ShowTableOfContents     -> OnShowTableOfContents (default: home topic)
    any of these            -> OnShowNoTopics, when the project has nothing to show

  The UI layer (VCL / FMX) handles OnShowTopic, e.g. by showing a help form.

  VCL: Application.HelpContext / HelpKeyword / HelpJump (and F1 on controls
  with HelpContext / HelpKeyword) already go through System.HelpIntfs.
  FMX has no help-system support of its own; call CWSHelpShowContext /
  CWSHelpShowKeyword from the F1 handler instead.

  Lifetime: the viewer is reference counted. CWSHelpRegisterViewer keeps the
  global instance alive until CWSHelpUnregisterViewer, which is also called
  from this unit's finalization (before System.HelpIntfs finalizes). When
  the help manager shuts down first, ShutDown just drops the manager
  reference. The project is NOT owned: set Project := nil (or unregister)
  before freeing it. }

interface

uses
  System.SysUtils, System.Classes, System.HelpIntfs,
  CWS.Help.Core.Project;

type
  /// <summary>Show ATopic and scroll to AAnchor ('' = top).</summary>
  TCWSHelpShowTopicEvent = reference to procedure(ATopic: TCWSHelpTopic; const AAnchor: string);
  /// <summary>Several topics share a keyword: return the one to show (or
  /// nil to cancel). Default: the first one.</summary>
  TCWSHelpSelectTopicEvent = reference to function(const AKeyword: string;
    const ATopics: TArray<TCWSHelpTopic>): TCWSHelpTopic;
  /// <summary>Search / index request with an optional initial text.</summary>
  TCWSHelpTextRequestEvent = reference to procedure(const AText: string);

  TCWSHelpSystemViewer = class(TInterfacedObject, ICustomHelpViewer, IExtendedHelpViewer,
    IExtendedHelpViewer2)
  private
    FProject: TCWSHelpProject;
    FViewerName: string;
    FHelpFile: string;
    FManager: IHelpManager;
    FViewerID: Integer;
    FOnShowTopic: TCWSHelpShowTopicEvent;
    FOnSelectTopic: TCWSHelpSelectTopicEvent;
    FOnShowTableOfContents: TProc;
    FOnShowSearch: TCWSHelpTextRequestEvent;
    FOnShowIndex: TCWSHelpTextRequestEvent;
    FOnSoftShutDown: TProc;
    FOnShowNoTopics: TProc;
    function NoTopics: Boolean;
    function ShowNoTopics: Boolean;
    function AcceptsHelpFile(const AHelpFileName: string): Boolean;
    function KeywordTopics(const AKeyword: string): TArray<TCWSHelpTopic>;
    function GetRegistered: Boolean;
  protected
    { ICustomHelpViewer }
    function GetViewerName: string;
    function UnderstandsKeyword(const HelpString: string): Integer;
    function GetHelpStrings(const HelpString: string): TStringList;
    function CanShowTableOfContents: Boolean;
    procedure ShowHelp(const HelpString: string);
    procedure NotifyID(const ViewerID: Integer);
    procedure SoftShutDown;
    procedure ShutDown;
    { IExtendedHelpViewer }
    function UnderstandsTopic(const Topic: string): Boolean;
    function UnderstandsContext(const ContextID: THelpContext; const HelpFileName: string): Boolean;
    procedure DisplayHelpByContext(const ContextID: THelpContext; const HelpFileName: string);
    { IExtendedHelpViewer2 }
    procedure DisplayIndex(const Topic: string);
    procedure DisplaySearch(const Topic: string);
  public
    /// <summary>AProject is referenced, not owned (may be nil).</summary>
    constructor Create(AProject: TCWSHelpProject);
    destructor Destroy; override;
    /// <summary>Registers with System.HelpIntfs (no-op when registered).</summary>
    procedure Register;
    /// <summary>Releases the registration (no-op when not registered).</summary>
    procedure Unregister;

    { Direct API (also used by the interface methods) }
    /// <summary>Calls OnShowTopic; False when ATopic is nil or no handler.</summary>
    function ShowTopic(ATopic: TCWSHelpTopic; const AAnchor: string = ''): Boolean;
    /// <summary>Resolves "id", "id#anchor", "topic:id#anchor" or a keyword.</summary>
    function ShowTopicRef(const ARef: string): Boolean;
    function ShowContext(AContext: THelpContext): Boolean;
    function ShowKeyword(const AKeyword: string): Boolean;
    procedure ShowTableOfContents;
    procedure DisplayTopic(const Topic: string); overload;
    procedure DisplayTopic(const Topic, Anchor: string); overload;

    property Project: TCWSHelpProject read FProject write FProject;
    property ViewerName: string read FViewerName write FViewerName;
    /// <summary>When set, context requests are only accepted for this help
    /// file name (compared by file name, case-insensitive) or for an empty
    /// one. '' (default) accepts every help file.</summary>
    property HelpFile: string read FHelpFile write FHelpFile;
    property Registered: Boolean read GetRegistered;
    property ViewerID: Integer read FViewerID;
    property OnShowTopic: TCWSHelpShowTopicEvent read FOnShowTopic write FOnShowTopic;
    property OnSelectTopic: TCWSHelpSelectTopicEvent read FOnSelectTopic write FOnSelectTopic;
    /// <summary>Default when unassigned: OnShowTopic(Project.Home, '').</summary>
    property OnShowTableOfContents: TProc read FOnShowTableOfContents write FOnShowTableOfContents;
    /// <summary>Default when unassigned: ShowTableOfContents.</summary>
    property OnShowSearch: TCWSHelpTextRequestEvent read FOnShowSearch write FOnShowSearch;
    /// <summary>Default when unassigned: ShowKeyword, else ShowTableOfContents.</summary>
    property OnShowIndex: TCWSHelpTextRequestEvent read FOnShowIndex write FOnShowIndex;
    /// <summary>The help system asks to hide all help windows.</summary>
    property OnSoftShutDown: TProc read FOnSoftShutDown write FOnSoftShutDown;
    /// <summary>The project has no topic with content (its folder does not exist, for
    /// example). When assigned, the viewer accepts every request to such a project and
    /// calls this in place of OnShowTopic, so that the application can say what is wrong;
    /// the ShowXxx methods return False. Default when unassigned: nothing is found.</summary>
    property OnShowNoTopics: TProc read FOnShowNoTopics write FOnShowNoTopics;
  end;

/// <summary>Creates (first call) and registers the global viewer for
/// AProject; later calls update Project / OnShowTopic. Returns the viewer
/// (owned by this unit; do not free).</summary>
function CWSHelpRegisterViewer(AProject: TCWSHelpProject;
  const AOnShowTopic: TCWSHelpShowTopicEvent): TCWSHelpSystemViewer;
/// <summary>Unregisters and releases the global viewer (safe to call twice).</summary>
procedure CWSHelpUnregisterViewer;
/// <summary>The global viewer or nil.</summary>
function CWSHelpGlobalViewer: TCWSHelpSystemViewer;

/// <summary>Help requests through System.HelpIntfs (all registered viewers,
/// usable from FMX). Return False instead of raising EHelpSystemException.</summary>
function CWSHelpShowContext(AContext: THelpContext; const AHelpFile: string = ''): Boolean;
function CWSHelpShowKeyword(const AKeyword: string; const AHelpFile: string = ''): Boolean;
function CWSHelpShowTopic(const ATopicRef: string; const AHelpFile: string = ''): Boolean;
function CWSHelpShowTableOfContents: Boolean;

implementation

var
  GViewer: TCWSHelpSystemViewer;
  GViewerRef: ICustomHelpViewer;

{ TCWSHelpSystemViewer }

constructor TCWSHelpSystemViewer.Create(AProject: TCWSHelpProject);
begin
  inherited Create;
  FProject := AProject;
  FViewerName := 'CWSHelp';
end;

destructor TCWSHelpSystemViewer.Destroy;
begin
  FManager := nil;
  inherited;
end;

procedure TCWSHelpSystemViewer.Register;
begin
  if FManager <> nil then
    Exit;
  // keeps a reference to Self while the method runs (Self may be a fresh object)
  System.HelpIntfs.RegisterViewer(Self as ICustomHelpViewer, FManager);
end;

procedure TCWSHelpSystemViewer.Unregister;
var
  LManager: IHelpManager;
  LKeepAlive: IInterface;
begin
  if FManager = nil then
    Exit;
  LKeepAlive := Self; // Release drops the manager's reference to us
  LManager := FManager;
  FManager := nil;
  LManager.Release(FViewerID);
  FViewerID := 0;
end;

function TCWSHelpSystemViewer.GetRegistered: Boolean;
begin
  Result := FManager <> nil;
end;

function TCWSHelpSystemViewer.NoTopics: Boolean;
begin
  Result := Assigned(FOnShowNoTopics) and (FProject <> nil) and (FProject.Home = nil);
end;

/// <summary>True when there is nothing to show and that was shown.</summary>
function TCWSHelpSystemViewer.ShowNoTopics: Boolean;
begin
  Result := NoTopics;
  if Result then
    FOnShowNoTopics();
end;

function TCWSHelpSystemViewer.AcceptsHelpFile(const AHelpFileName: string): Boolean;
begin
  Result := (FHelpFile = '') or (AHelpFileName = '') or
    SameText(ExtractFileName(FHelpFile), ExtractFileName(AHelpFileName));
end;

function TCWSHelpSystemViewer.KeywordTopics(const AKeyword: string): TArray<TCWSHelpTopic>;
begin
  if (FProject = nil) or (AKeyword.Trim = '') then
    Result := nil
  else
    Result := FProject.FindByKeyword(AKeyword);
end;

function TCWSHelpSystemViewer.ShowTopic(ATopic: TCWSHelpTopic; const AAnchor: string): Boolean;
begin
  if FProject <> nil then
    ATopic := FProject.ContentTopic(ATopic);
  Result := (ATopic <> nil) and Assigned(FOnShowTopic);
  if Result then
    FOnShowTopic(ATopic, AAnchor);
end;

function TCWSHelpSystemViewer.ShowKeyword(const AKeyword: string): Boolean;
var
  LTopics: TArray<TCWSHelpTopic>;
  LTopic: TCWSHelpTopic;
begin
  if ShowNoTopics then
    Exit(False);
  LTopics := KeywordTopics(AKeyword);
  if Length(LTopics) = 0 then
    Exit(False);
  if (Length(LTopics) > 1) and Assigned(FOnSelectTopic) then
  begin
    LTopic := FOnSelectTopic(AKeyword, LTopics);
    if LTopic = nil then
      Exit(True); // handled: the user cancelled
  end
  else
    LTopic := LTopics[0];
  Result := ShowTopic(LTopic, '');
end;

function TCWSHelpSystemViewer.ShowTopicRef(const ARef: string): Boolean;
var
  LTopic: TCWSHelpTopic;
  LAnchor: string;
begin
  if (FProject = nil) or ShowNoTopics then
    Exit(False);
  if (ARef.IndexOf('#') < 0) and ShowKeyword(ARef) then
    Exit(True);
  Result := FProject.ResolveTopicRef(ARef, LTopic, LAnchor) and (ARef.Trim <> '') and
    ShowTopic(LTopic, LAnchor);
end;

function TCWSHelpSystemViewer.ShowContext(AContext: THelpContext): Boolean;
begin
  Result := (FProject <> nil) and not ShowNoTopics and
    ShowTopic(FProject.FindByContext(AContext), '');
end;

procedure TCWSHelpSystemViewer.ShowTableOfContents;
begin
  if Assigned(FOnShowTableOfContents) then
    FOnShowTableOfContents()
  else if (FProject <> nil) and not ShowNoTopics then
    ShowTopic(FProject.Home, '');
end;

{ ICustomHelpViewer }

function TCWSHelpSystemViewer.GetViewerName: string;
begin
  Result := FViewerName;
end;

function TCWSHelpSystemViewer.UnderstandsKeyword(const HelpString: string): Integer;
var
  LTopic: TCWSHelpTopic;
  LAnchor: string;
begin
  if NoTopics then
    Exit(1);
  Result := Length(KeywordTopics(HelpString));
  if (Result = 0) and (FProject <> nil) and (HelpString.Trim <> '') and
    FProject.ResolveTopicRef(HelpString, LTopic, LAnchor) then
    Result := 1;
end;

function TCWSHelpSystemViewer.GetHelpStrings(const HelpString: string): TStringList;
begin
  // The help manager owns (frees) the list.
  Result := TStringList.Create;
  if UnderstandsKeyword(HelpString) > 0 then
    Result.Add(HelpString);
end;

function TCWSHelpSystemViewer.CanShowTableOfContents: Boolean;
begin
  Result := (FProject <> nil) and ((FProject.TopicCount > 0) or NoTopics);
end;

procedure TCWSHelpSystemViewer.ShowHelp(const HelpString: string);
begin
  ShowTopicRef(HelpString);
end;

procedure TCWSHelpSystemViewer.NotifyID(const ViewerID: Integer);
begin
  FViewerID := ViewerID;
end;

procedure TCWSHelpSystemViewer.SoftShutDown;
begin
  if Assigned(FOnSoftShutDown) then
    FOnSoftShutDown();
end;

procedure TCWSHelpSystemViewer.ShutDown;
begin
  // The manager is going away and releases us itself: never call Release here.
  FManager := nil;
  FViewerID := 0;
end;

{ IExtendedHelpViewer }

function TCWSHelpSystemViewer.UnderstandsTopic(const Topic: string): Boolean;
var
  LTopic: TCWSHelpTopic;
  LAnchor: string;
begin
  Result := NoTopics or ((FProject <> nil) and (Topic.Trim <> '') and
    FProject.ResolveTopicRef(Topic, LTopic, LAnchor));
end;

procedure TCWSHelpSystemViewer.DisplayTopic(const Topic: string);
begin
  ShowTopicRef(Topic);
end;

procedure TCWSHelpSystemViewer.DisplayTopic(const Topic, Anchor: string);
var
  LTopic: TCWSHelpTopic;
  LAnchor: string;
begin
  if (FProject <> nil) and not ShowNoTopics and
    FProject.ResolveTopicRef(Topic, LTopic, LAnchor) then
  begin
    if Anchor <> '' then
      LAnchor := Anchor;
    ShowTopic(LTopic, LAnchor);
  end;
end;

function TCWSHelpSystemViewer.UnderstandsContext(const ContextID: THelpContext;
  const HelpFileName: string): Boolean;
begin
  // 0 = a menu item without a context
  Result := (FProject <> nil) and AcceptsHelpFile(HelpFileName) and
    ((NoTopics and (ContextID <> 0)) or (FProject.FindByContext(ContextID) <> nil));
end;

procedure TCWSHelpSystemViewer.DisplayHelpByContext(const ContextID: THelpContext;
  const HelpFileName: string);
begin
  ShowContext(ContextID);
end;

{ IExtendedHelpViewer2 }

procedure TCWSHelpSystemViewer.DisplayIndex(const Topic: string);
begin
  if Assigned(FOnShowIndex) then
    FOnShowIndex(Topic)
  else if not ShowKeyword(Topic) then
    ShowTableOfContents;
end;

procedure TCWSHelpSystemViewer.DisplaySearch(const Topic: string);
begin
  if Assigned(FOnShowSearch) then
    FOnShowSearch(Topic)
  else
    ShowTableOfContents;
end;

{ Global viewer }

function CWSHelpRegisterViewer(AProject: TCWSHelpProject;
  const AOnShowTopic: TCWSHelpShowTopicEvent): TCWSHelpSystemViewer;
begin
  if GViewer = nil then
  begin
    GViewer := TCWSHelpSystemViewer.Create(AProject);
    GViewerRef := GViewer;
  end;
  GViewer.Project := AProject;
  GViewer.OnShowTopic := AOnShowTopic;
  GViewer.Register;
  Result := GViewer;
end;

procedure CWSHelpUnregisterViewer;
begin
  if GViewer = nil then
    Exit;
  GViewer.Unregister;
  GViewer.OnShowTopic := nil;
  GViewer.OnSelectTopic := nil;
  GViewer.OnShowTableOfContents := nil;
  GViewer.OnShowSearch := nil;
  GViewer.OnShowIndex := nil;
  GViewer.OnSoftShutDown := nil;
  GViewer.OnShowNoTopics := nil;
  GViewer.Project := nil;
  GViewer := nil;
  GViewerRef := nil;
end;

function CWSHelpGlobalViewer: TCWSHelpSystemViewer;
begin
  Result := GViewer;
end;

{ Help system requests }

function CWSHelpShowContext(AContext: THelpContext; const AHelpFile: string): Boolean;
var
  LSystem: IHelpSystem;
begin
  Result := GetHelpSystem(LSystem);
  if not Result then
    Exit;
  try
    LSystem.ShowContextHelp(AContext, AHelpFile);
  except
    on EHelpSystemException do
      Result := False;
  end;
end;

function CWSHelpShowKeyword(const AKeyword, AHelpFile: string): Boolean;
var
  LSystem: IHelpSystem2;
begin
  Result := GetHelpSystem(LSystem) and LSystem.UnderstandsKeyword(AKeyword, AHelpFile);
  if not Result then
    Exit;
  try
    LSystem.ShowHelp(AKeyword, AHelpFile);
  except
    on EHelpSystemException do
      Result := False;
  end;
end;

function CWSHelpShowTopic(const ATopicRef, AHelpFile: string): Boolean;
var
  LSystem: IHelpSystem;
begin
  Result := GetHelpSystem(LSystem);
  if not Result then
    Exit;
  try
    LSystem.ShowTopicHelp(ATopicRef, AHelpFile);
  except
    on EHelpSystemException do
      Result := False;
  end;
end;

function CWSHelpShowTableOfContents: Boolean;
var
  LSystem: IHelpSystem;
begin
  Result := GetHelpSystem(LSystem);
  if not Result then
    Exit;
  try
    LSystem.ShowTableOfContents;
  except
    on EHelpSystemException do
      Result := False;
  end;
end;

initialization

finalization
  CWSHelpUnregisterViewer;

end.
