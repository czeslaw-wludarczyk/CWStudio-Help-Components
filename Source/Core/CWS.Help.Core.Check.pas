unit CWS.Help.Core.Check;

{ Consistency check of a help project for editors and build scripts: missing
  files, duplicates, broken links, anchors and images. Links are resolved the
  way the help containers follow them. RTL only. }

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections,
  CWS.Help.Core.Document, CWS.Help.Core.Content, CWS.Help.Core.Project;

type
  TCWSHelpIssueKind = (hikMissingFile, hikDuplicateId, hikDuplicateFile, hikDuplicateContext,
    hikMissingHome, hikBrokenTopicLink, hikBrokenAnchor, hikMissingImage, hikUnusedFile);

  TCWSHelpIssue = record
    Kind: TCWSHelpIssueKind;
    /// <summary>False for warnings.</summary>
    IsError: Boolean;
    /// <summary>Topic with the problem; nil for project-wide issues.</summary>
    Topic: TCWSHelpTopic;
    /// <summary>The link, image, file or id concerned.</summary>
    Target: string;
    Message: string;
  end;

  TCWSHelpProjectChecker = class
  public
    /// <summary>Issues of the topics in reading order, then the project-wide
    /// ones. Topic files are read anew (the document cache is not used). Call
    /// Reindex first when the tree was changed through properties.</summary>
    class function Check(AProject: TCWSHelpProject): TArray<TCWSHelpIssue>; static;
  end;

implementation

uses
  System.Generics.Defaults;

type
  TChecker = class
  private
    FProject: TCWSHelpProject;
    FIssues: TList<TCWSHelpIssue>;
    /// freshly parsed documents of the topics whose file exists
    FDocuments: TObjectDictionary<TCWSHelpTopic, TCWSHelpDocument>;
    /// heading ids per topic, compared like TCWSHelpLayoutData does
    FAnchors: TObjectDictionary<TCWSHelpTopic, TDictionary<string, Boolean>>;
    /// kind + target of the issues of the current topic
    FReported: TDictionary<string, Boolean>;
    FIds: TDictionary<string, Boolean>;
    FFiles: TDictionary<string, Boolean>;
    FContexts: TDictionary<Integer, TCWSHelpTopic>;
    procedure Add(AKind: TCWSHelpIssueKind; ATopic: TCWSHelpTopic; const ATarget,
      AMessage: string);
    procedure ParseTopics;
    procedure CheckEntry(ATopic: TCWSHelpTopic);
    procedure CheckContent(ATopic: TCWSHelpTopic);
    procedure CheckLink(ATopic: TCWSHelpTopic; ALink: TCWSHelpLink);
    procedure CheckAnchor(ATopic, ATarget: TCWSHelpTopic; const AAnchor, AUrl: string);
    procedure CheckImage(ATopic: TCWSHelpTopic; AImage: TCWSHelpImage);
    procedure CheckHome;
    procedure CheckUnusedFiles;
  public
    constructor Create(AProject: TCWSHelpProject);
    destructor Destroy; override;
    procedure Run;
    property Issues: TList<TCWSHelpIssue> read FIssues;
  end;

constructor TChecker.Create(AProject: TCWSHelpProject);
begin
  inherited Create;
  FProject := AProject;
  FIssues := TList<TCWSHelpIssue>.Create;
  FDocuments := TObjectDictionary<TCWSHelpTopic, TCWSHelpDocument>.Create([doOwnsValues]);
  FAnchors := TObjectDictionary<TCWSHelpTopic, TDictionary<string, Boolean>>.Create(
    [doOwnsValues]);
  FReported := TDictionary<string, Boolean>.Create;
  FIds := TDictionary<string, Boolean>.Create;
  FFiles := TDictionary<string, Boolean>.Create;
  FContexts := TDictionary<Integer, TCWSHelpTopic>.Create;
end;

destructor TChecker.Destroy;
begin
  FContexts.Free;
  FFiles.Free;
  FIds.Free;
  FReported.Free;
  FAnchors.Free;
  FDocuments.Free;
  FIssues.Free;
  inherited;
end;

procedure TChecker.Add(AKind: TCWSHelpIssueKind; ATopic: TCWSHelpTopic; const ATarget,
  AMessage: string);
var
  LIssue: TCWSHelpIssue;
begin
  LIssue.Kind := AKind;
  LIssue.IsError := not (AKind in [hikDuplicateFile, hikDuplicateContext, hikUnusedFile]);
  LIssue.Topic := ATopic;
  LIssue.Target := ATarget;
  LIssue.Message := AMessage;
  FIssues.Add(LIssue);
end;

procedure TChecker.ParseTopics;
var
  LIndex: Integer;
  LTopic: TCWSHelpTopic;
  LDocument: TCWSHelpDocument;
  LAnchors: TDictionary<string, Boolean>;
begin
  for LIndex := 0 to FProject.TopicCount - 1 do
  begin
    LTopic := FProject.Topics[LIndex];
    LDocument := FProject.ParseTopic(LTopic);
    if LDocument = nil then
      Continue;
    FDocuments.Add(LTopic, LDocument);
    LAnchors := TDictionary<string, Boolean>.Create(TIStringComparer.Ordinal);
    FAnchors.Add(LTopic, LAnchors);
    LDocument.Walk(
      procedure(const ANode: TCWSHelpNode; var AContinue: Boolean)
      begin
        if (ANode is TCWSHelpHeading) and (TCWSHelpHeading(ANode).AnchorId <> '') then
          LAnchors.AddOrSetValue(TCWSHelpHeading(ANode).AnchorId, True);
      end);
  end;
end;

procedure TChecker.CheckEntry(ATopic: TCWSHelpTopic);
var
  LContext: Integer;
  LOther: TCWSHelpTopic;
begin
  if ATopic.Id <> '' then
  begin
    if FIds.ContainsKey(ATopic.Id.ToLower) then
      Add(hikDuplicateId, ATopic, ATopic.Id,
        Format('The id "%s" is used by more than one topic', [ATopic.Id]))
    else
      FIds.Add(ATopic.Id.ToLower, True);
  end;
  if ATopic.HasContent then
  begin
    if not FProject.Source.Exists(ATopic.FileName) then
      Add(hikMissingFile, ATopic, ATopic.FileName,
        Format('The file "%s" does not exist', [ATopic.FileName]));
    if FFiles.ContainsKey(ATopic.FileName.ToLower) then
      Add(hikDuplicateFile, ATopic, ATopic.FileName,
        Format('The file "%s" is used by more than one topic', [ATopic.FileName]))
    else
      FFiles.Add(ATopic.FileName.ToLower, True);
  end;
  for LContext in ATopic.HelpContexts do
    if not FContexts.TryGetValue(LContext, LOther) then
      FContexts.Add(LContext, ATopic)
    else if LOther <> ATopic then
      Add(hikDuplicateContext, ATopic, IntToStr(LContext),
        Format('The help context %d is already used by "%s"', [LContext, LOther.Title]));
end;

procedure TChecker.CheckContent(ATopic: TCWSHelpTopic);
var
  LDocument: TCWSHelpDocument;
begin
  if not FDocuments.TryGetValue(ATopic, LDocument) then
    Exit;
  FReported.Clear;
  LDocument.Walk(
    procedure(const ANode: TCWSHelpNode; var AContinue: Boolean)
    begin
      if ANode is TCWSHelpLink then
        CheckLink(ATopic, TCWSHelpLink(ANode))
      else if ANode is TCWSHelpImage then
        CheckImage(ATopic, TCWSHelpImage(ANode));
    end);
end;

procedure TChecker.CheckLink(ATopic: TCWSHelpTopic; ALink: TCWSHelpLink);
var
  LTarget: TCWSHelpLinkTarget;
  LUrl, LAnchor, LFile, LExtension: string;
  LHash: Integer;
  LTopic: TCWSHelpTopic;

  procedure Broken;
  begin
    if FReported.ContainsKey('L' + LTarget.Url) then
      Exit;
    FReported.Add('L' + LTarget.Url, True);
    Add(hikBrokenTopicLink, ATopic, LTarget.Url,
      Format('The link "%s" leads to no topic', [LTarget.Url]));
  end;

begin
  LTarget := ALink.Target;
  case LTarget.Kind of
    hlkAnchor:
      CheckAnchor(ATopic, ATopic, LTarget.Anchor, LTarget.Url);
    hlkInternalTopic:
      if LTarget.Topic = '' then
        CheckAnchor(ATopic, ATopic, LTarget.Anchor, LTarget.Url)
      else if FProject.ResolveTopicRef(LTarget.Topic, LTopic, LAnchor) then
        CheckAnchor(ATopic, LTopic, LTarget.Anchor, LTarget.Url)
      else
        Broken;
    hlkOther:
      begin
        if LTarget.Scheme <> '' then
          Exit;
        // relative link to another topic file ("install.md#setup")
        LUrl := LTarget.Url;
        LHash := LUrl.IndexOf('#');
        LAnchor := '';
        if LHash >= 0 then
        begin
          LAnchor := LUrl.Substring(LHash + 1);
          LUrl := LUrl.Substring(0, LHash);
        end;
        if LUrl = '' then
          Exit;
        LFile := TCWSHelpContentSource.ResolvePath(ATopic.FileName, LUrl);
        LTopic := FProject.FindByFile(LFile);
        if LTopic <> nil then
          CheckAnchor(ATopic, LTopic, LAnchor, LTarget.Url)
        else
        begin
          LExtension := ExtractFileExt(LFile);
          if SameText(LExtension, '.md') or SameText(LExtension, '.markdown') then
            Broken;
        end;
      end;
  end;
end;

procedure TChecker.CheckAnchor(ATopic, ATarget: TCWSHelpTopic; const AAnchor, AUrl: string);
var
  LId: string;
  LAnchors: TDictionary<string, Boolean>;
begin
  // as TCWSHelpViewer.ShowTopic and TCWSHelpLayout.GetAnchorY
  if (AAnchor = '') or not FAnchors.TryGetValue(ATarget, LAnchors) then
    Exit;
  LId := AAnchor;
  if LId.StartsWith('#') then
    LId := Copy(LId, 2, MaxInt);
  if LAnchors.ContainsKey(LId) or FReported.ContainsKey('A' + AUrl) then
    Exit;
  FReported.Add('A' + AUrl, True);
  Add(hikBrokenAnchor, ATopic, AUrl,
    Format('No heading "%s" in "%s"', [LId, ATarget.FileName]));
end;

procedure TChecker.CheckImage(ATopic: TCWSHelpTopic; AImage: TCWSHelpImage);
var
  LSource: string;
begin
  LSource := AImage.Source;
  // http:, data:, file: ... are not part of the content (a drive letter is not a scheme)
  if TCWSHelpLinkTarget.Parse(LSource).Scheme <> '' then
    Exit;
  if FProject.Source.Exists(FProject.ResolveResource(ATopic, LSource)) or
    FReported.ContainsKey('I' + LSource) then
    Exit;
  FReported.Add('I' + LSource, True);
  Add(hikMissingImage, ATopic, LSource, Format('The image "%s" does not exist', [LSource]));
end;

procedure TChecker.CheckHome;
begin
  if (FProject.HomeId <> '') and
    (FProject.ContentTopic(FProject.FindTopic(FProject.HomeId)) = nil) then
    Add(hikMissingHome, nil, FProject.HomeId,
      Format('The home topic "%s" does not exist or has no content', [FProject.HomeId]));
end;

procedure TChecker.CheckUnusedFiles;

  function IsHidden(const APath: string): Boolean;
  var
    LPart: string;
  begin
    for LPart in APath.Split(['/']) do
      if LPart.StartsWith('.') or SameText(LPart, '__history') or
        SameText(LPart, '__recovery') then
        Exit(True);
    Result := False;
  end;

var
  LFile: string;
begin
  for LFile in FProject.Source.ListFiles('.md') do
    if not IsHidden(LFile) and (FProject.FindByFile(LFile) = nil) then
      Add(hikUnusedFile, nil, LFile, Format('The file "%s" is not used by any topic', [LFile]));
end;

procedure TChecker.Run;
var
  LIndex: Integer;
begin
  // forget the cached file list: files may have been added or deleted
  if FProject.Source is TCWSHelpFolderSource then
    TCWSHelpFolderSource(FProject.Source).Refresh;
  ParseTopics;
  for LIndex := 0 to FProject.TopicCount - 1 do
  begin
    CheckEntry(FProject.Topics[LIndex]);
    CheckContent(FProject.Topics[LIndex]);
  end;
  CheckHome;
  CheckUnusedFiles;
end;

class function TCWSHelpProjectChecker.Check(AProject: TCWSHelpProject): TArray<TCWSHelpIssue>;
var
  LChecker: TChecker;
begin
  LChecker := TChecker.Create(AProject);
  try
    LChecker.Run;
    Result := LChecker.Issues.ToArray;
  finally
    LChecker.Free;
  end;
end;

end.
