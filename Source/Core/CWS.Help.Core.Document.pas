unit CWS.Help.Core.Document;

{ Document tree (AST) produced by the Markdown parser and consumed by the
  layout engine. Parent nodes own their children. RTL only. }

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections;

type
  TCWSHelpNodeKind = (
    // block nodes
    hnkDocument, hnkHeading, hnkParagraph, hnkBlockQuote, hnkCallout, hnkList,
    hnkListItem, hnkCodeBlock, hnkThematicBreak, hnkTable, hnkTableRow, hnkTableCell,
    // inline nodes
    hnkText, hnkEmphasis, hnkStrong, hnkStrikethrough, hnkInlineCode, hnkLink,
    hnkImage, hnkLineBreak, hnkSoftBreak);

  TCWSHelpCalloutKind = (hckNote, hckTip, hckImportant, hckWarning, hckCaution);
  TCWSHelpTaskState = (htsNone, htsUnchecked, htsChecked);
  TCWSHelpTableAlign = (htaDefault, htaLeft, htaCenter, htaRight);

  /// <summary>Classification of a link URL.
  /// hlkInternalTopic: "topic:name#anchor"; hlkAnchor: "#id";
  /// hlkExternal: http, https, mailto; hlkApp: "app:action?params";
  /// hlkOther: anything else (relative paths, other schemes).</summary>
  TCWSHelpLinkKind = (hlkInternalTopic, hlkAnchor, hlkExternal, hlkApp, hlkOther);

  TCWSHelpLinkTarget = record
    Kind: TCWSHelpLinkKind;
    Url: string;
    Scheme: string;
    Topic: string;
    Anchor: string;
    Action: string;
    Params: string;
    class function Parse(const AUrl: string): TCWSHelpLinkTarget; static;
  end;

  TCWSHelpNode = class;

  /// <summary>Visitor callback for TCWSHelpNode.Walk. Set AContinue to False
  /// to stop the walk.</summary>
  TCWSHelpNodeVisitProc = reference to procedure(const ANode: TCWSHelpNode;
    var AContinue: Boolean);

  TCWSHelpNode = class abstract
  private
    FParent: TCWSHelpNode;
    FChildren: TObjectList<TCWSHelpNode>;
    function GetChild(AIndex: Integer): TCWSHelpNode;
    function GetChildCount: Integer;
    function GetFirstChild: TCWSHelpNode;
    function GetLastChild: TCWSHelpNode;
    function DoWalk(const AProc: TCWSHelpNodeVisitProc): Boolean;
    procedure DumpTo(ABuilder: TStringBuilder; AIndent: Integer);
  protected
    function GetKind: TCWSHelpNodeKind; virtual; abstract;
    /// <summary>Attributes appended to the node name in Dump output.</summary>
    function DumpAttributes: string; virtual;
    procedure CollectPlainText(ABuilder: TStringBuilder); virtual;
    class function QuoteDump(const AText: string): string; static;
  public
    destructor Destroy; override;
    /// <summary>Appends ANode (takes ownership) and returns it.</summary>
    function AddChild(ANode: TCWSHelpNode): TCWSHelpNode;
    procedure InsertChild(AIndex: Integer; ANode: TCWSHelpNode);
    /// <summary>Removes the child from the list without freeing it;
    /// the caller becomes the owner.</summary>
    function ExtractChild(AIndex: Integer): TCWSHelpNode;
    procedure DeleteChild(AIndex: Integer);
    procedure ClearChildren;
    function IndexOfChild(ANode: TCWSHelpNode): Integer;
    /// <summary>Moves all children of ASource to the end of this node.</summary>
    procedure TakeChildrenFrom(ASource: TCWSHelpNode);
    function IsBlock: Boolean;
    function IsInline: Boolean;
    /// <summary>Concatenated plain text of all inline descendants.</summary>
    function PlainText: string;
    /// <summary>Pre-order traversal of this node and all descendants.</summary>
    procedure Walk(const AProc: TCWSHelpNodeVisitProc);
    /// <summary>Indented debug representation (one node per line).</summary>
    function Dump: string;
    property Kind: TCWSHelpNodeKind read GetKind;
    property Parent: TCWSHelpNode read FParent;
    property Children[AIndex: Integer]: TCWSHelpNode read GetChild; default;
    property ChildCount: Integer read GetChildCount;
    property FirstChild: TCWSHelpNode read GetFirstChild;
    property LastChild: TCWSHelpNode read GetLastChild;
  end;

  TCWSHelpNodeClass = class of TCWSHelpNode;

  { Block nodes }

  TCWSHelpHeading = class;

  TCWSHelpDocument = class(TCWSHelpNode)
  protected
    function GetKind: TCWSHelpNodeKind; override;
  public
    /// <summary>Finds a heading by anchor id (case-insensitive) or nil.</summary>
    function FindHeading(const AAnchorId: string): TCWSHelpHeading;
    /// <summary>Plain text of the first level-1 heading, or ''.</summary>
    function Title: string;
  end;

  TCWSHelpHeading = class(TCWSHelpNode)
  private
    FLevel: Integer;
    FAnchorId: string;
    FHasExplicitId: Boolean;
  protected
    function GetKind: TCWSHelpNodeKind; override;
    function DumpAttributes: string; override;
  public
    constructor Create(ALevel: Integer);
    property Level: Integer read FLevel write FLevel;
    property AnchorId: string read FAnchorId write FAnchorId;
    property HasExplicitId: Boolean read FHasExplicitId write FHasExplicitId;
  end;

  TCWSHelpParagraph = class(TCWSHelpNode)
  protected
    function GetKind: TCWSHelpNodeKind; override;
  end;

  TCWSHelpBlockQuote = class(TCWSHelpNode)
  protected
    function GetKind: TCWSHelpNodeKind; override;
  end;

  TCWSHelpCallout = class(TCWSHelpNode)
  private
    FCalloutKind: TCWSHelpCalloutKind;
    FTitle: string;
  protected
    function GetKind: TCWSHelpNodeKind; override;
    function DumpAttributes: string; override;
  public
    constructor Create(AKind: TCWSHelpCalloutKind);
    property CalloutKind: TCWSHelpCalloutKind read FCalloutKind write FCalloutKind;
    /// <summary>Custom title; empty means "use the default caption".</summary>
    property Title: string read FTitle write FTitle;
  end;

  TCWSHelpList = class(TCWSHelpNode)
  private
    FOrdered: Boolean;
    FStart: Integer;
    FTight: Boolean;
    FMarker: Char;
  protected
    function GetKind: TCWSHelpNodeKind; override;
    function DumpAttributes: string; override;
  public
    constructor Create(AOrdered: Boolean; AStart: Integer; AMarker: Char);
    property Ordered: Boolean read FOrdered write FOrdered;
    property Start: Integer read FStart write FStart;
    property Tight: Boolean read FTight write FTight;
    /// <summary>Bullet char ('-', '+', '*') or ordered delimiter ('.', ')').</summary>
    property Marker: Char read FMarker write FMarker;
  end;

  TCWSHelpListItem = class(TCWSHelpNode)
  private
    FTaskState: TCWSHelpTaskState;
  protected
    function GetKind: TCWSHelpNodeKind; override;
    function DumpAttributes: string; override;
  public
    property TaskState: TCWSHelpTaskState read FTaskState write FTaskState;
  end;

  TCWSHelpCodeBlock = class(TCWSHelpNode)
  private
    FInfo: string;
    FCode: string;
    FFenced: Boolean;
    function GetLanguage: string;
  protected
    function GetKind: TCWSHelpNodeKind; override;
    function DumpAttributes: string; override;
    procedure CollectPlainText(ABuilder: TStringBuilder); override;
  public
    /// <summary>Full info string after the opening fence.</summary>
    property Info: string read FInfo write FInfo;
    /// <summary>First word of the info string.</summary>
    property Language: string read GetLanguage;
    /// <summary>Code text, lines separated by #10, no trailing line break.</summary>
    property Code: string read FCode write FCode;
    property Fenced: Boolean read FFenced write FFenced;
  end;

  TCWSHelpThematicBreak = class(TCWSHelpNode)
  protected
    function GetKind: TCWSHelpNodeKind; override;
  end;

  TCWSHelpTable = class(TCWSHelpNode)
  private
    FAlignments: TArray<TCWSHelpTableAlign>;
    function GetColumnCount: Integer;
    function GetAlignment(AColumn: Integer): TCWSHelpTableAlign;
  protected
    function GetKind: TCWSHelpNodeKind; override;
    function DumpAttributes: string; override;
  public
    property Alignments: TArray<TCWSHelpTableAlign> read FAlignments write FAlignments;
    property Alignment[AColumn: Integer]: TCWSHelpTableAlign read GetAlignment;
    property ColumnCount: Integer read GetColumnCount;
  end;

  TCWSHelpTableRow = class(TCWSHelpNode)
  private
    FIsHeader: Boolean;
  protected
    function GetKind: TCWSHelpNodeKind; override;
    function DumpAttributes: string; override;
  public
    property IsHeader: Boolean read FIsHeader write FIsHeader;
  end;

  TCWSHelpTableCell = class(TCWSHelpNode)
  private
    FAlign: TCWSHelpTableAlign;
  protected
    function GetKind: TCWSHelpNodeKind; override;
    function DumpAttributes: string; override;
  public
    property Align: TCWSHelpTableAlign read FAlign write FAlign;
  end;

  { Inline nodes }

  TCWSHelpText = class(TCWSHelpNode)
  private
    FText: string;
  protected
    function GetKind: TCWSHelpNodeKind; override;
    function DumpAttributes: string; override;
    procedure CollectPlainText(ABuilder: TStringBuilder); override;
  public
    constructor Create(const AText: string);
    property Text: string read FText write FText;
  end;

  TCWSHelpEmphasis = class(TCWSHelpNode)
  protected
    function GetKind: TCWSHelpNodeKind; override;
  end;

  TCWSHelpStrong = class(TCWSHelpNode)
  protected
    function GetKind: TCWSHelpNodeKind; override;
  end;

  TCWSHelpStrikethrough = class(TCWSHelpNode)
  protected
    function GetKind: TCWSHelpNodeKind; override;
  end;

  TCWSHelpInlineCode = class(TCWSHelpNode)
  private
    FCode: string;
  protected
    function GetKind: TCWSHelpNodeKind; override;
    function DumpAttributes: string; override;
    procedure CollectPlainText(ABuilder: TStringBuilder); override;
  public
    constructor Create(const ACode: string);
    property Code: string read FCode write FCode;
  end;

  TCWSHelpLink = class(TCWSHelpNode)
  private
    FTarget: TCWSHelpLinkTarget;
    FTitle: string;
    function GetUrl: string;
    procedure SetUrl(const AValue: string);
  protected
    function GetKind: TCWSHelpNodeKind; override;
    function DumpAttributes: string; override;
  public
    constructor Create(const AUrl, ATitle: string);
    property Url: string read GetUrl write SetUrl;
    property Title: string read FTitle write FTitle;
    property Target: TCWSHelpLinkTarget read FTarget;
  end;

  TCWSHelpImage = class(TCWSHelpNode)
  private
    FSource: string;
    FAlt: string;
    FTitle: string;
    FWidth: Single;
    FHeight: Single;
  protected
    function GetKind: TCWSHelpNodeKind; override;
    function DumpAttributes: string; override;
    procedure CollectPlainText(ABuilder: TStringBuilder); override;
  public
    constructor Create(const ASource, AAlt, ATitle: string);
    property Source: string read FSource write FSource;
    property Alt: string read FAlt write FAlt;
    property Title: string read FTitle write FTitle;
    /// <summary>Requested width in logical pixels; 0 = not specified.</summary>
    property Width: Single read FWidth write FWidth;
    /// <summary>Requested height in logical pixels; 0 = not specified.</summary>
    property Height: Single read FHeight write FHeight;
  end;

  TCWSHelpLineBreak = class(TCWSHelpNode)
  protected
    function GetKind: TCWSHelpNodeKind; override;
    procedure CollectPlainText(ABuilder: TStringBuilder); override;
  end;

  TCWSHelpSoftBreak = class(TCWSHelpNode)
  protected
    function GetKind: TCWSHelpNodeKind; override;
    procedure CollectPlainText(ABuilder: TStringBuilder); override;
  end;

const
  CWSHelpNodeKindNames: array[TCWSHelpNodeKind] of string = (
    'Document', 'Heading', 'Paragraph', 'BlockQuote', 'Callout', 'List',
    'ListItem', 'CodeBlock', 'ThematicBreak', 'Table', 'TableRow', 'TableCell',
    'Text', 'Emphasis', 'Strong', 'Strikethrough', 'InlineCode', 'Link',
    'Image', 'LineBreak', 'SoftBreak');
  CWSHelpCalloutKindNames: array[TCWSHelpCalloutKind] of string = (
    'Note', 'Tip', 'Important', 'Warning', 'Caution');
  CWSHelpTableAlignNames: array[TCWSHelpTableAlign] of string = (
    'default', 'left', 'center', 'right');
  CWSHelpLinkKindNames: array[TCWSHelpLinkKind] of string = (
    'topic', 'anchor', 'external', 'app', 'other');

implementation

uses
  System.Math;

function FormatDumpFloat(AValue: Single): string;
begin
  Result := FloatToStr(AValue, TFormatSettings.Invariant);
end;

{ TCWSHelpLinkTarget }

class function TCWSHelpLinkTarget.Parse(const AUrl: string): TCWSHelpLinkTarget;
var
  LColon, LIndex, LHash, LQuery: Integer;
  LRest: string;
  LValidScheme: Boolean;
begin
  Result := Default(TCWSHelpLinkTarget);
  Result.Url := AUrl;
  Result.Kind := hlkOther;
  if AUrl.StartsWith('#') then
  begin
    Result.Kind := hlkAnchor;
    Result.Anchor := Copy(AUrl, 2, MaxInt);
    Exit;
  end;

  LColon := Pos(':', AUrl);
  // A scheme needs at least 2 chars so that "C:\file" is not taken as a scheme.
  LValidScheme := LColon > 2;
  if LValidScheme then
    for LIndex := 1 to LColon - 1 do
      if not (CharInSet(AUrl[LIndex], ['a'..'z', 'A'..'Z']) or
        ((LIndex > 1) and CharInSet(AUrl[LIndex], ['0'..'9', '+', '.', '-']))) then
      begin
        LValidScheme := False;
        Break;
      end;
  if not LValidScheme then
    Exit;

  Result.Scheme := LowerCase(Copy(AUrl, 1, LColon - 1));
  LRest := Copy(AUrl, LColon + 1, MaxInt);
  if LRest.StartsWith('//') and ((Result.Scheme = 'topic') or (Result.Scheme = 'app')) then
    LRest := Copy(LRest, 3, MaxInt);

  if Result.Scheme = 'topic' then
  begin
    Result.Kind := hlkInternalTopic;
    LHash := Pos('#', LRest);
    if LHash > 0 then
    begin
      Result.Topic := Copy(LRest, 1, LHash - 1);
      Result.Anchor := Copy(LRest, LHash + 1, MaxInt);
    end
    else
      Result.Topic := LRest;
  end
  else if Result.Scheme = 'app' then
  begin
    Result.Kind := hlkApp;
    LQuery := Pos('?', LRest);
    if LQuery > 0 then
    begin
      Result.Action := Copy(LRest, 1, LQuery - 1);
      Result.Params := Copy(LRest, LQuery + 1, MaxInt);
    end
    else
      Result.Action := LRest;
  end
  else if (Result.Scheme = 'http') or (Result.Scheme = 'https') or (Result.Scheme = 'mailto') then
    Result.Kind := hlkExternal;
end;

{ TCWSHelpNode }

destructor TCWSHelpNode.Destroy;
begin
  FChildren.Free;
  inherited;
end;

function TCWSHelpNode.AddChild(ANode: TCWSHelpNode): TCWSHelpNode;
begin
  InsertChild(ChildCount, ANode);
  Result := ANode;
end;

procedure TCWSHelpNode.InsertChild(AIndex: Integer; ANode: TCWSHelpNode);
begin
  Assert(ANode <> nil);
  Assert(ANode.FParent = nil, 'Node already has a parent');
  if FChildren = nil then
    FChildren := TObjectList<TCWSHelpNode>.Create(True);
  FChildren.Insert(AIndex, ANode);
  ANode.FParent := Self;
end;

function TCWSHelpNode.ExtractChild(AIndex: Integer): TCWSHelpNode;
begin
  Result := FChildren.ExtractAt(AIndex);
  Result.FParent := nil;
end;

procedure TCWSHelpNode.DeleteChild(AIndex: Integer);
begin
  FChildren.Delete(AIndex);
end;

procedure TCWSHelpNode.ClearChildren;
begin
  if FChildren <> nil then
    FChildren.Clear;
end;

function TCWSHelpNode.IndexOfChild(ANode: TCWSHelpNode): Integer;
var
  LIndex: Integer;
begin
  // Search from the end: callers typically look for recently added nodes.
  if FChildren <> nil then
    for LIndex := FChildren.Count - 1 downto 0 do
      if FChildren[LIndex] = ANode then
        Exit(LIndex);
  Result := -1;
end;

procedure TCWSHelpNode.TakeChildrenFrom(ASource: TCWSHelpNode);
begin
  while ASource.ChildCount > 0 do
    AddChild(ASource.ExtractChild(0));
end;

function TCWSHelpNode.GetChild(AIndex: Integer): TCWSHelpNode;
begin
  Result := FChildren[AIndex];
end;

function TCWSHelpNode.GetChildCount: Integer;
begin
  if FChildren = nil then
    Result := 0
  else
    Result := FChildren.Count;
end;

function TCWSHelpNode.GetFirstChild: TCWSHelpNode;
begin
  if ChildCount = 0 then
    Result := nil
  else
    Result := FChildren[0];
end;

function TCWSHelpNode.GetLastChild: TCWSHelpNode;
begin
  if ChildCount = 0 then
    Result := nil
  else
    Result := FChildren[FChildren.Count - 1];
end;

function TCWSHelpNode.IsBlock: Boolean;
begin
  Result := Kind <= hnkTableCell;
end;

function TCWSHelpNode.IsInline: Boolean;
begin
  Result := not IsBlock;
end;

procedure TCWSHelpNode.CollectPlainText(ABuilder: TStringBuilder);
var
  LIndex: Integer;
begin
  for LIndex := 0 to ChildCount - 1 do
    FChildren[LIndex].CollectPlainText(ABuilder);
end;

function TCWSHelpNode.PlainText: string;
var
  LBuilder: TStringBuilder;
begin
  LBuilder := TStringBuilder.Create;
  try
    CollectPlainText(LBuilder);
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
end;

function TCWSHelpNode.DoWalk(const AProc: TCWSHelpNodeVisitProc): Boolean;
var
  LIndex: Integer;
begin
  Result := True;
  AProc(Self, Result);
  if not Result then
    Exit;
  for LIndex := 0 to ChildCount - 1 do
    if not FChildren[LIndex].DoWalk(AProc) then
      Exit(False);
end;

procedure TCWSHelpNode.Walk(const AProc: TCWSHelpNodeVisitProc);
begin
  DoWalk(AProc);
end;

function TCWSHelpNode.DumpAttributes: string;
begin
  Result := '';
end;

class function TCWSHelpNode.QuoteDump(const AText: string): string;
begin
  Result := '"' + AText.Replace('\', '\\').Replace(#10, '\n').Replace('"', '\"') + '"';
end;

procedure TCWSHelpNode.DumpTo(ABuilder: TStringBuilder; AIndent: Integer);
var
  LAttributes: string;
  LIndex: Integer;
begin
  ABuilder.Append(' ', AIndent * 2);
  ABuilder.Append(CWSHelpNodeKindNames[Kind]);
  LAttributes := DumpAttributes;
  if LAttributes <> '' then
    ABuilder.Append(' ').Append(LAttributes);
  ABuilder.Append(#10);
  for LIndex := 0 to ChildCount - 1 do
    FChildren[LIndex].DumpTo(ABuilder, AIndent + 1);
end;

function TCWSHelpNode.Dump: string;
var
  LBuilder: TStringBuilder;
begin
  LBuilder := TStringBuilder.Create;
  try
    DumpTo(LBuilder, 0);
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
end;

{ TCWSHelpDocument }

function TCWSHelpDocument.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkDocument;
end;

function TCWSHelpDocument.FindHeading(const AAnchorId: string): TCWSHelpHeading;
var
  LFound: TCWSHelpHeading;
begin
  LFound := nil;
  Walk(
    procedure(const ANode: TCWSHelpNode; var AContinue: Boolean)
    begin
      if (ANode is TCWSHelpHeading) and SameText(TCWSHelpHeading(ANode).AnchorId, AAnchorId) then
      begin
        LFound := TCWSHelpHeading(ANode);
        AContinue := False;
      end;
    end);
  Result := LFound;
end;

function TCWSHelpDocument.Title: string;
var
  LTitle: string;
begin
  LTitle := '';
  Walk(
    procedure(const ANode: TCWSHelpNode; var AContinue: Boolean)
    begin
      if (ANode is TCWSHelpHeading) and (TCWSHelpHeading(ANode).Level = 1) then
      begin
        LTitle := ANode.PlainText;
        AContinue := False;
      end;
    end);
  Result := LTitle;
end;

{ TCWSHelpHeading }

constructor TCWSHelpHeading.Create(ALevel: Integer);
begin
  inherited Create;
  FLevel := EnsureRange(ALevel, 1, 6);
end;

function TCWSHelpHeading.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkHeading;
end;

function TCWSHelpHeading.DumpAttributes: string;
begin
  Result := 'level=' + IntToStr(FLevel) + ' id=' + QuoteDump(FAnchorId);
  if FHasExplicitId then
    Result := Result + ' explicit';
end;

{ TCWSHelpParagraph }

function TCWSHelpParagraph.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkParagraph;
end;

{ TCWSHelpBlockQuote }

function TCWSHelpBlockQuote.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkBlockQuote;
end;

{ TCWSHelpCallout }

constructor TCWSHelpCallout.Create(AKind: TCWSHelpCalloutKind);
begin
  inherited Create;
  FCalloutKind := AKind;
end;

function TCWSHelpCallout.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkCallout;
end;

function TCWSHelpCallout.DumpAttributes: string;
begin
  Result := 'kind=' + CWSHelpCalloutKindNames[FCalloutKind];
  if FTitle <> '' then
    Result := Result + ' title=' + QuoteDump(FTitle);
end;

{ TCWSHelpList }

constructor TCWSHelpList.Create(AOrdered: Boolean; AStart: Integer; AMarker: Char);
begin
  inherited Create;
  FOrdered := AOrdered;
  FStart := AStart;
  FMarker := AMarker;
  FTight := True;
end;

function TCWSHelpList.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkList;
end;

function TCWSHelpList.DumpAttributes: string;
const
  TightNames: array[Boolean] of string = ('loose', 'tight');
begin
  if FOrdered then
    Result := 'ordered start=' + IntToStr(FStart)
  else
    Result := 'bullet';
  Result := Result + ' ' + TightNames[FTight];
end;

{ TCWSHelpListItem }

function TCWSHelpListItem.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkListItem;
end;

function TCWSHelpListItem.DumpAttributes: string;
begin
  case FTaskState of
    htsUnchecked: Result := 'task=unchecked';
    htsChecked: Result := 'task=checked';
  else
    Result := '';
  end;
end;

{ TCWSHelpCodeBlock }

function TCWSHelpCodeBlock.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkCodeBlock;
end;

function TCWSHelpCodeBlock.GetLanguage: string;
var
  LSpace: Integer;
begin
  Result := Trim(FInfo);
  LSpace := Result.IndexOfAny([' ', #9]);
  if LSpace >= 0 then
    Result := Copy(Result, 1, LSpace);
end;

function TCWSHelpCodeBlock.DumpAttributes: string;
begin
  Result := '';
  if FInfo <> '' then
    Result := 'info=' + QuoteDump(FInfo) + ' ';
  Result := Result + QuoteDump(FCode);
end;

procedure TCWSHelpCodeBlock.CollectPlainText(ABuilder: TStringBuilder);
begin
  ABuilder.Append(FCode);
end;

{ TCWSHelpThematicBreak }

function TCWSHelpThematicBreak.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkThematicBreak;
end;

{ TCWSHelpTable }

function TCWSHelpTable.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkTable;
end;

function TCWSHelpTable.GetColumnCount: Integer;
begin
  Result := Length(FAlignments);
end;

function TCWSHelpTable.GetAlignment(AColumn: Integer): TCWSHelpTableAlign;
begin
  if (AColumn >= 0) and (AColumn < Length(FAlignments)) then
    Result := FAlignments[AColumn]
  else
    Result := htaDefault;
end;

function TCWSHelpTable.DumpAttributes: string;
var
  LAlign: TCWSHelpTableAlign;
begin
  Result := 'columns=' + IntToStr(ColumnCount) + ' align=';
  for LAlign in FAlignments do
    Result := Result + CWSHelpTableAlignNames[LAlign][1];
end;

{ TCWSHelpTableRow }

function TCWSHelpTableRow.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkTableRow;
end;

function TCWSHelpTableRow.DumpAttributes: string;
begin
  if FIsHeader then
    Result := 'header'
  else
    Result := '';
end;

{ TCWSHelpTableCell }

function TCWSHelpTableCell.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkTableCell;
end;

function TCWSHelpTableCell.DumpAttributes: string;
begin
  if FAlign = htaDefault then
    Result := ''
  else
    Result := 'align=' + CWSHelpTableAlignNames[FAlign];
end;

{ TCWSHelpText }

constructor TCWSHelpText.Create(const AText: string);
begin
  inherited Create;
  FText := AText;
end;

function TCWSHelpText.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkText;
end;

function TCWSHelpText.DumpAttributes: string;
begin
  Result := QuoteDump(FText);
end;

procedure TCWSHelpText.CollectPlainText(ABuilder: TStringBuilder);
begin
  ABuilder.Append(FText);
end;

{ TCWSHelpEmphasis }

function TCWSHelpEmphasis.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkEmphasis;
end;

{ TCWSHelpStrong }

function TCWSHelpStrong.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkStrong;
end;

{ TCWSHelpStrikethrough }

function TCWSHelpStrikethrough.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkStrikethrough;
end;

{ TCWSHelpInlineCode }

constructor TCWSHelpInlineCode.Create(const ACode: string);
begin
  inherited Create;
  FCode := ACode;
end;

function TCWSHelpInlineCode.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkInlineCode;
end;

function TCWSHelpInlineCode.DumpAttributes: string;
begin
  Result := QuoteDump(FCode);
end;

procedure TCWSHelpInlineCode.CollectPlainText(ABuilder: TStringBuilder);
begin
  ABuilder.Append(FCode);
end;

{ TCWSHelpLink }

constructor TCWSHelpLink.Create(const AUrl, ATitle: string);
begin
  inherited Create;
  SetUrl(AUrl);
  FTitle := ATitle;
end;

function TCWSHelpLink.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkLink;
end;

function TCWSHelpLink.GetUrl: string;
begin
  Result := FTarget.Url;
end;

procedure TCWSHelpLink.SetUrl(const AValue: string);
begin
  FTarget := TCWSHelpLinkTarget.Parse(AValue);
end;

function TCWSHelpLink.DumpAttributes: string;
begin
  Result := 'url=' + QuoteDump(Url) + ' kind=' + CWSHelpLinkKindNames[FTarget.Kind];
  if FTitle <> '' then
    Result := Result + ' title=' + QuoteDump(FTitle);
end;

{ TCWSHelpImage }

constructor TCWSHelpImage.Create(const ASource, AAlt, ATitle: string);
begin
  inherited Create;
  FSource := ASource;
  FAlt := AAlt;
  FTitle := ATitle;
end;

function TCWSHelpImage.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkImage;
end;

function TCWSHelpImage.DumpAttributes: string;
begin
  Result := 'src=' + QuoteDump(FSource) + ' alt=' + QuoteDump(FAlt);
  if FTitle <> '' then
    Result := Result + ' title=' + QuoteDump(FTitle);
  if FWidth > 0 then
    Result := Result + ' width=' + FormatDumpFloat(FWidth);
  if FHeight > 0 then
    Result := Result + ' height=' + FormatDumpFloat(FHeight);
end;

procedure TCWSHelpImage.CollectPlainText(ABuilder: TStringBuilder);
begin
  ABuilder.Append(FAlt);
end;

{ TCWSHelpLineBreak }

function TCWSHelpLineBreak.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkLineBreak;
end;

procedure TCWSHelpLineBreak.CollectPlainText(ABuilder: TStringBuilder);
begin
  ABuilder.Append(#10);
end;

{ TCWSHelpSoftBreak }

function TCWSHelpSoftBreak.GetKind: TCWSHelpNodeKind;
begin
  Result := hnkSoftBreak;
end;

procedure TCWSHelpSoftBreak.CollectPlainText(ABuilder: TStringBuilder);
begin
  ABuilder.Append(' ');
end;

end.
