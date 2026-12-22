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
  the "contexts" of help.json topics) and press F1. }

interface

uses
  System.SysUtils, System.Classes, System.Types, System.UITypes,
  Winapi.Windows, Winapi.Messages,
  Vcl.Controls, Vcl.Forms,
  CWS.Help.Core.Project, CWS.Help.Core.HelpSystem,
  CWS.Help.Vcl.Viewer, CWS.Help.Vcl.Container;

type
  /// <summary>Look of the viewer inside the help form.</summary>
  TCWSHelpFormStyle = (hfsLight, hfsDark, hfsFollowVclStyle);

  TCWSHelpForm = class(TForm)
  private class var
    FInstance: TCWSHelpForm;
    FSavedBounds: TRect;
    FHasBounds: Boolean;
  private
    FContainer: TCWSHelpContainer;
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
    class function HasInstance: Boolean;
    /// <summary>Frees the singleton (safe when none exists).</summary>
    class procedure ReleaseInstance;
    property Container: TCWSHelpContainer read FContainer;
  end;

  TCWSHelpManager = class(TComponent)
  private class var
    FActiveManager: TCWSHelpManager;
  private
    FContentPath: string;
    FResourceName: string;
    FFormCaption: string;
    FStyleSheet: TCWSHelpFormStyle;
    FActive: Boolean;
    FExternalProject: TCWSHelpProject;
    FOwnedProject: TCWSHelpProject;
    function GetProject: TCWSHelpProject;
    procedure SetProject(AValue: TCWSHelpProject);
    procedure SetContentPath(const AValue: string);
    procedure SetResourceName(const AValue: string);
    procedure SetFormCaption(const AValue: string);
    procedure SetStyleSheet(AValue: TCWSHelpFormStyle);
    procedure SetActive(AValue: Boolean);
    procedure Activate;
    procedure Deactivate;
    procedure Reactivate;
    procedure LoadProject;
    procedure ReleaseOwnedProject;
    procedure ApplyStyle(AContainer: TCWSHelpContainer);
    function PrepareForm: TCWSHelpForm;
    procedure DisplayTopic(ATopic: TCWSHelpTopic; const AAnchor: string);
  protected
    procedure Loaded; override;
  public
    destructor Destroy; override;
    /// <summary>Shows the help window at the home topic (or keeps the current topic).</summary>
    function ShowHelp: Boolean;
    /// <summary>Topic reference: "id", "id#anchor", "topic:id#anchor", keyword.</summary>
    function ShowTopic(const ARef: string): Boolean;
    /// <summary>Topic that declares the help context.</summary>
    function ShowContext(AContext: Integer): Boolean;
    /// <summary>Opens the help window on the Search tab.</summary>
    function ShowSearch(const AText: string = ''): Boolean;
    /// <summary>Hides the help window (when it exists).</summary>
    procedure HideHelp;
    /// <summary>The loaded project (external or owned) or nil while inactive.</summary>
    property Project: TCWSHelpProject read GetProject write SetProject;
  published
    /// <summary>Folder or .zip file with help.json and Markdown topics.</summary>
    property ContentPath: string read FContentPath write SetContentPath;
    /// <summary>RCDATA resource name of a zip archive (takes precedence over ContentPath).</summary>
    property ResourceName: string read FResourceName write SetResourceName;
    property FormCaption: string read FFormCaption write SetFormCaption;
    property StyleSheet: TCWSHelpFormStyle read FStyleSheet write SetStyleSheet default hfsLight;
    /// <summary>Loads the project and registers it with the help system.</summary>
    property Active: Boolean read FActive write SetActive default False;
  end;

implementation

uses
  System.IOUtils,
  CWS.Help.Core.Content, CWS.Help.Core.Style;

{ TCWSHelpForm }

constructor TCWSHelpForm.Create(AOwner: TComponent);
begin
  CreateNew(AOwner);
  Caption := 'Help';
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

destructor TCWSHelpManager.Destroy;
begin
  Deactivate;
  ReleaseOwnedProject;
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
  if (FActive) and TCWSHelpForm.HasInstance and not (csDesigning in ComponentState) then
    TCWSHelpForm.Instance.Caption := AValue;
end;

procedure TCWSHelpManager.SetStyleSheet(AValue: TCWSHelpFormStyle);
begin
  FStyleSheet := AValue;
  if FActive and TCWSHelpForm.HasInstance and not (csDesigning in ComponentState) then
    ApplyStyle(TCWSHelpForm.Instance.Container);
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
    FOwnedProject := TCWSHelpProject.CreateFromPath(FContentPath)
  else
    raise ECWSHelpProjectError.Create('TCWSHelpManager: set ContentPath, ResourceName or Project');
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
  if TCWSHelpForm.HasInstance then
  begin
    LForm := TCWSHelpForm.Instance;
    if (GetProject <> nil) and (LForm.Container.Project = GetProject) then
    begin
      LForm.Hide;
      LForm.Container.Project := nil;
    end;
  end;
  ReleaseOwnedProject;
end;

procedure TCWSHelpManager.ApplyStyle(AContainer: TCWSHelpContainer);
begin
  case FStyleSheet of
    hfsLight:
      begin
        AContainer.Viewer.FollowVclStyle := False;
        AContainer.Viewer.StyleSheet.LoadPreset(hspLight);
      end;
    hfsDark:
      begin
        AContainer.Viewer.FollowVclStyle := False;
        AContainer.Viewer.StyleSheet.LoadPreset(hspDark);
      end;
    hfsFollowVclStyle:
      AContainer.Viewer.FollowVclStyle := True;
  end;
end;

function TCWSHelpManager.PrepareForm: TCWSHelpForm;
begin
  Result := nil;
  if (GetProject = nil) or not FActive then
    Exit;
  Result := TCWSHelpForm.Instance;
  if FFormCaption <> '' then
    Result.Caption := FFormCaption
  else
    Result.Caption := GetProject.Title;
  ApplyStyle(Result.Container);
  if Result.Container.Project <> GetProject then
    Result.Container.Project := GetProject;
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
  if LForm.WindowState = wsMinimized then
    LForm.WindowState := wsNormal;
  LForm.Show;
  LForm.BringToFront;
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
    if LForm.WindowState = wsMinimized then
      LForm.WindowState := wsNormal;
    LForm.Show;
    LForm.BringToFront;
  end;
end;

function TCWSHelpManager.ShowTopic(const ARef: string): Boolean;
var
  LTopic: TCWSHelpTopic;
  LAnchor: string;
begin
  Result := (GetProject <> nil) and FActive and
    GetProject.ResolveTopicRef(ARef, LTopic, LAnchor);
  if Result then
    DisplayTopic(LTopic, LAnchor);
end;

function TCWSHelpManager.ShowContext(AContext: Integer): Boolean;
var
  LTopic: TCWSHelpTopic;
begin
  Result := False;
  if (GetProject = nil) or not FActive then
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
  LForm := PrepareForm;
  Result := LForm <> nil;
  if Result then
  begin
    if LForm.Container.Topic = nil then
      LForm.Container.GoHome;
    if LForm.WindowState = wsMinimized then
      LForm.WindowState := wsNormal;
    LForm.Show;
    LForm.BringToFront;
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
