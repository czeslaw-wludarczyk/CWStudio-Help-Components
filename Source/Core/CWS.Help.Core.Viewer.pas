unit CWS.Help.Core.Viewer;

{ Framework independent part of the public API of the VCL and FMX controls:
  event types, zoom limits / steps, the options of the contents tree and the
  decoding of "app:" link parameters.

  Both control layers use these types, so an event handler has the same
  signature in a VCL and in an FMX application. This is the only unit (besides
  the unit of the control) a handler needs for its declaration. RTL only. }

interface

uses
  System.Classes,
  CWS.Help.Core.Document;

const
  /// <summary>Zoom of the viewers in percent: limits and default.</summary>
  CWSHelpMinZoom = 25;
  CWSHelpMaxZoom = 500;
  CWSHelpDefaultZoom = 100;
  /// <summary>Step of ZoomIn / ZoomOut below and above CWSHelpLargeZoom.</summary>
  CWSHelpZoomStep = 10;
  CWSHelpLargeZoomStep = 50;
  CWSHelpLargeZoom = 200;
  /// <summary>Upper limit of Indent and RowHeight of TCWSHelpTreeOptions.</summary>
  CWSHelpMaxTreeSize = 200;

type
  /// <summary>Same type as in CWS.Help.Core.Document (repeated here so event
  /// handlers can be declared with this unit alone).</summary>
  TCWSHelpLinkTarget = CWS.Help.Core.Document.TCWSHelpLinkTarget;

  /// <summary>Fired when a link is clicked. Set AHandled to True to suppress
  /// the default behaviour.</summary>
  TCWSHelpLinkClickEvent = procedure(Sender: TObject; const ATarget: TCWSHelpLinkTarget;
    var AHandled: Boolean) of object;

  /// <summary>Fired by the viewer for "topic:name#anchor" links (when not
  /// handled earlier).</summary>
  TCWSHelpTopicLinkEvent = procedure(Sender: TObject; const ATopic, AAnchor: string) of object;

  /// <summary>Fired by the container before it follows a link to a topic. Set
  /// AHandled to True to suppress the navigation.</summary>
  TCWSHelpContainerTopicLinkEvent = procedure(Sender: TObject; const ATopic, AAnchor: string;
    var AHandled: Boolean) of object;

  /// <summary>Fired for "app:action?name=value" links. AParams holds
  /// Name=Value pairs; it belongs to the caller and is only valid during the
  /// event.</summary>
  TCWSHelpAppLinkEvent = procedure(Sender: TObject; const AAction: string;
    AParams: TStrings) of object;

  /// <summary>Lets the application supply the image ASource (as written in the
  /// Markdown text): set AStream or AFileName, or leave both unchanged for the
  /// default lookup (help project, then BaseDirectory).
  /// Ownership: a stream assigned to AStream belongs to the image provider,
  /// which reads it from its current position and FREES it right after the
  /// event. Create a new stream for every call and do not free or keep it. When
  /// the stream holds no readable image, AFileName (or ASource when it is empty)
  /// is tried next. The result is cached until the document or BaseDirectory
  /// changes.</summary>
  TCWSHelpResolveImageEvent = procedure(Sender: TObject; const ASource: string;
    var AFileName: string; var AStream: TStream) of object;

  /// <summary>Fired by the container after a topic was opened. ATopic is the
  /// topic id.</summary>
  TCWSHelpTopicChangeEvent = procedure(Sender: TObject; const ATopic: string) of object;

  /// <summary>What the contents tree of the containers (VCL and FMX) shows and does.
  /// The defaults give the complete tree. Changes at run time take effect at once.</summary>
  TCWSHelpTreeOptions = class(TPersistent)
  private
    FOwner: TPersistent;
    FUpdateCount: Integer;
    FChanged: Boolean;
    FShowHeadings: Boolean;
    FHeadingMinLevel: Integer;
    FHeadingMaxLevel: Integer;
    FExpandOnLoad: Boolean;
    FExpandCurrent: Boolean;
    FShowExpandButtons: Boolean;
    FExpandGroupOnClick: Boolean;
    FSyncSelection: Boolean;
    FHotTrack: Boolean;
    FShowHints: Boolean;
    FIndent: Integer;
    FRowHeight: Integer;
    FOnChange: TNotifyEvent;
    procedure SetFlag(var AField: Boolean; AValue: Boolean);
    procedure SetSize(var AField: Integer; AValue: Integer);
    procedure SetShowHeadings(AValue: Boolean);
    procedure SetHeadingMinLevel(AValue: Integer);
    procedure SetHeadingMaxLevel(AValue: Integer);
    procedure SetExpandOnLoad(AValue: Boolean);
    procedure SetExpandCurrent(AValue: Boolean);
    procedure SetShowExpandButtons(AValue: Boolean);
    procedure SetExpandGroupOnClick(AValue: Boolean);
    procedure SetSyncSelection(AValue: Boolean);
    procedure SetHotTrack(AValue: Boolean);
    procedure SetShowHints(AValue: Boolean);
    procedure SetIndent(AValue: Integer);
    procedure SetRowHeight(AValue: Integer);
  protected
    function GetOwner: TPersistent; override;
    procedure Changed; virtual;
  public
    /// <summary>AOwner is the component that publishes the options (for the Object
    /// Inspector); it does not free them.</summary>
    constructor Create(AOwner: TPersistent = nil);
    procedure Assign(ASource: TPersistent); override;
    /// <summary>Several changes with one OnChange (at the last EndUpdate, only when
    /// something has changed).</summary>
    procedure BeginUpdate;
    procedure EndUpdate;
    /// <summary>The headings of ADocument the tree shows, in reading order. A level 1
    /// heading at the start of a topic is its title, which the topic node shows
    /// already.</summary>
    function Headings(ADocument: TCWSHelpDocument): TArray<TCWSHelpHeading>;
    /// <summary>True when the two options select the same headings.</summary>
    function SameHeadings(AOther: TCWSHelpTreeOptions): Boolean;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  published
    /// <summary>Headings of the current topic as nodes below it.</summary>
    property ShowHeadings: Boolean read FShowHeadings write SetShowHeadings default True;
    /// <summary>First and last heading level shown (1..6). Setting one of them moves the
    /// other one along, so that the first is never above the last.</summary>
    property HeadingMinLevel: Integer read FHeadingMinLevel write SetHeadingMinLevel default 2;
    property HeadingMaxLevel: Integer read FHeadingMaxLevel write SetHeadingMaxLevel default 3;
    /// <summary>The whole tree is open after loading; False = only the path to the current
    /// topic. A change at run time opens or closes the tree in the same way.</summary>
    property ExpandOnLoad: Boolean read FExpandOnLoad write SetExpandOnLoad default True;
    /// <summary>The node of a topic is opened when the topic becomes the current one.</summary>
    property ExpandCurrent: Boolean read FExpandCurrent write SetExpandCurrent default True;
    /// <summary>Expand buttons. False = the whole tree is open and nothing collapses, neither
    /// by mouse nor by keyboard: ExpandOnLoad, ExpandCurrent and ExpandGroupOnClick have
    /// no effect then.</summary>
    property ShowExpandButtons: Boolean read FShowExpandButtons
      write SetShowExpandButtons default True;
    /// <summary>A click on a group without content opens or closes it.</summary>
    property ExpandGroupOnClick: Boolean read FExpandGroupOnClick
      write SetExpandGroupOnClick default True;
    /// <summary>The tree follows navigation made elsewhere (links, back / forward, search,
    /// code). False = the selection and the headings change by a choice in the tree
    /// only.</summary>
    property SyncSelection: Boolean read FSyncSelection write SetSyncSelection default True;
    /// <summary>Highlights the row under the pointer, in a look that has such a highlight (the
    /// native looks have none).</summary>
    property HotTrack: Boolean read FHotTrack write SetHotTrack default True;
    /// <summary>Hint with the whole text of a row that is cut off.</summary>
    property ShowHints: Boolean read FShowHints write SetShowHints default True;
    /// <summary>Offset of each tree level in logical pixels; 0 = that of the look.</summary>
    property Indent: Integer read FIndent write SetIndent default 0;
    /// <summary>Height of a row in logical pixels; 0 = that of the look.</summary>
    property RowHeight: Integer read FRowHeight write SetRowHeight default 0;
  end;

/// <summary>Limits a zoom value to CWSHelpMinZoom..CWSHelpMaxZoom.</summary>
function CWSHelpClampZoom(AZoom: Integer): Integer;
/// <summary>Next larger zoom value of ZoomIn (clamped).</summary>
function CWSHelpZoomIn(AZoom: Integer): Integer;
/// <summary>Next smaller zoom value of ZoomOut (clamped).</summary>
function CWSHelpZoomOut(AZoom: Integer): Integer;
/// <summary>Splits the parameters of an "app:" link ("a=1&amp;b=x%20y") into
/// Name=Value pairs (URL decoded). A parameter without a value is stored as
/// "Name="; the last one of duplicate names wins. AList is cleared first.</summary>
procedure CWSHelpParseLinkParams(const AParams: string; AList: TStrings);

implementation

uses
  System.SysUtils, System.Math, System.NetEncoding;

function CWSHelpClampZoom(AZoom: Integer): Integer;
begin
  Result := EnsureRange(AZoom, CWSHelpMinZoom, CWSHelpMaxZoom);
end;

function CWSHelpZoomIn(AZoom: Integer): Integer;
begin
  if AZoom >= CWSHelpLargeZoom then
    Result := CWSHelpClampZoom(AZoom + CWSHelpLargeZoomStep)
  else
    Result := CWSHelpClampZoom(AZoom + CWSHelpZoomStep);
end;

function CWSHelpZoomOut(AZoom: Integer): Integer;
begin
  if AZoom > CWSHelpLargeZoom then
    Result := CWSHelpClampZoom(AZoom - CWSHelpLargeZoomStep)
  else
    Result := CWSHelpClampZoom(AZoom - CWSHelpZoomStep);
end;

{ TCWSHelpTreeOptions }

constructor TCWSHelpTreeOptions.Create(AOwner: TPersistent);
begin
  inherited Create;
  FOwner := AOwner;
  FShowHeadings := True;
  FHeadingMinLevel := 2;
  FHeadingMaxLevel := 3;
  FExpandOnLoad := True;
  FExpandCurrent := True;
  FShowExpandButtons := True;
  FExpandGroupOnClick := True;
  FSyncSelection := True;
  FHotTrack := True;
  FShowHints := True;
end;

function TCWSHelpTreeOptions.GetOwner: TPersistent;
begin
  Result := FOwner;
end;

procedure TCWSHelpTreeOptions.Assign(ASource: TPersistent);
var
  LSource: TCWSHelpTreeOptions;
begin
  if not (ASource is TCWSHelpTreeOptions) then
  begin
    inherited Assign(ASource);
    Exit;
  end;
  LSource := TCWSHelpTreeOptions(ASource);
  BeginUpdate;
  try
    ShowHeadings := LSource.ShowHeadings;
    HeadingMinLevel := LSource.HeadingMinLevel;
    HeadingMaxLevel := LSource.HeadingMaxLevel;
    ExpandOnLoad := LSource.ExpandOnLoad;
    ExpandCurrent := LSource.ExpandCurrent;
    ShowExpandButtons := LSource.ShowExpandButtons;
    ExpandGroupOnClick := LSource.ExpandGroupOnClick;
    SyncSelection := LSource.SyncSelection;
    HotTrack := LSource.HotTrack;
    ShowHints := LSource.ShowHints;
    Indent := LSource.Indent;
    RowHeight := LSource.RowHeight;
  finally
    EndUpdate;
  end;
end;

procedure TCWSHelpTreeOptions.BeginUpdate;
begin
  Inc(FUpdateCount);
end;

procedure TCWSHelpTreeOptions.EndUpdate;
begin
  Dec(FUpdateCount);
  if (FUpdateCount = 0) and FChanged then
    Changed;
end;

procedure TCWSHelpTreeOptions.Changed;
begin
  FChanged := FUpdateCount > 0;
  if not FChanged and Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TCWSHelpTreeOptions.SetFlag(var AField: Boolean; AValue: Boolean);
begin
  if AField <> AValue then
  begin
    AField := AValue;
    Changed;
  end;
end;

procedure TCWSHelpTreeOptions.SetSize(var AField: Integer; AValue: Integer);
begin
  AValue := EnsureRange(AValue, 0, CWSHelpMaxTreeSize);
  if AField <> AValue then
  begin
    AField := AValue;
    Changed;
  end;
end;

procedure TCWSHelpTreeOptions.SetHeadingMinLevel(AValue: Integer);
begin
  AValue := EnsureRange(AValue, 1, 6);
  if FHeadingMinLevel <> AValue then
  begin
    FHeadingMinLevel := AValue;
    FHeadingMaxLevel := Max(FHeadingMaxLevel, AValue);
    Changed;
  end;
end;

procedure TCWSHelpTreeOptions.SetHeadingMaxLevel(AValue: Integer);
begin
  AValue := EnsureRange(AValue, 1, 6);
  if FHeadingMaxLevel <> AValue then
  begin
    FHeadingMaxLevel := AValue;
    FHeadingMinLevel := Min(FHeadingMinLevel, AValue);
    Changed;
  end;
end;

procedure TCWSHelpTreeOptions.SetShowHeadings(AValue: Boolean);
begin
  SetFlag(FShowHeadings, AValue);
end;

procedure TCWSHelpTreeOptions.SetExpandOnLoad(AValue: Boolean);
begin
  SetFlag(FExpandOnLoad, AValue);
end;

procedure TCWSHelpTreeOptions.SetExpandCurrent(AValue: Boolean);
begin
  SetFlag(FExpandCurrent, AValue);
end;

procedure TCWSHelpTreeOptions.SetShowExpandButtons(AValue: Boolean);
begin
  SetFlag(FShowExpandButtons, AValue);
end;

procedure TCWSHelpTreeOptions.SetExpandGroupOnClick(AValue: Boolean);
begin
  SetFlag(FExpandGroupOnClick, AValue);
end;

procedure TCWSHelpTreeOptions.SetSyncSelection(AValue: Boolean);
begin
  SetFlag(FSyncSelection, AValue);
end;

procedure TCWSHelpTreeOptions.SetHotTrack(AValue: Boolean);
begin
  SetFlag(FHotTrack, AValue);
end;

procedure TCWSHelpTreeOptions.SetShowHints(AValue: Boolean);
begin
  SetFlag(FShowHints, AValue);
end;

procedure TCWSHelpTreeOptions.SetIndent(AValue: Integer);
begin
  SetSize(FIndent, AValue);
end;

procedure TCWSHelpTreeOptions.SetRowHeight(AValue: Integer);
begin
  SetSize(FRowHeight, AValue);
end;

function TCWSHelpTreeOptions.SameHeadings(AOther: TCWSHelpTreeOptions): Boolean;
begin
  Result := (FShowHeadings = AOther.FShowHeadings) and (not FShowHeadings or
    ((FHeadingMinLevel = AOther.FHeadingMinLevel) and
    (FHeadingMaxLevel = AOther.FHeadingMaxLevel)));
end;

function TCWSHelpTreeOptions.Headings(ADocument: TCWSHelpDocument): TArray<TCWSHelpHeading>;
var
  LResult: TArray<TCWSHelpHeading>;
  LFirst: Boolean;
begin
  LResult := nil;
  LFirst := True;
  if FShowHeadings and (ADocument <> nil) then
    ADocument.Walk(
      procedure(const ANode: TCWSHelpNode; var AContinue: Boolean)
      var
        LHeading: TCWSHelpHeading;
        LTitle: Boolean;
      begin
        if not (ANode is TCWSHelpHeading) then
          Exit;
        LHeading := TCWSHelpHeading(ANode);
        LTitle := LFirst and (LHeading.Level = 1);
        LFirst := False;
        if not LTitle and InRange(LHeading.Level, FHeadingMinLevel, FHeadingMaxLevel) and
          (LHeading.AnchorId <> '') then
          LResult := LResult + [LHeading];
      end);
  Result := LResult;
end;

procedure CWSHelpParseLinkParams(const AParams: string; AList: TStrings);
var
  LPair, LName, LValue: string;
  LEq, LIndex: Integer;
begin
  AList.Clear;
  for LPair in AParams.Split(['&']) do
  begin
    if LPair = '' then
      Continue;
    LEq := Pos('=', LPair);
    if LEq > 0 then
    begin
      LName := TNetEncoding.URL.Decode(Copy(LPair, 1, LEq - 1));
      LValue := TNetEncoding.URL.Decode(Copy(LPair, LEq + 1, MaxInt));
    end
    else
    begin
      LName := TNetEncoding.URL.Decode(LPair);
      LValue := '';
    end;
    // not Values[]: assigning an empty value would delete the entry
    LIndex := AList.IndexOfName(LName);
    if LIndex >= 0 then
      AList[LIndex] := LName + AList.NameValueSeparator + LValue
    else
      AList.Add(LName + AList.NameValueSeparator + LValue);
  end;
end;

end.
