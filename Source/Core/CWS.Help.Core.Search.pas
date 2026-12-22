unit CWS.Help.Core.Search;

{ Full-text search over all topics of a TCWSHelpProject. RTL only.

  * Tokens are runs of letters/digits/'_' (Unicode aware).
  * Matching is case- and diacritics-insensitive (CWSHelpFoldText: lower
    case + Latin-1 / Latin Extended-A accents removed, e.g. Polish 'zolw' matches '\u017C\u00F3\u0142w').
  * All query terms must match (AND); the last term also matches as a
    prefix unless the query ends with a space.
  * Weights: topic title 10, H1 5, H2 3, H3-H6 2, body text 1;
    score = sum over terms of ln(1 + weight) * idf; prefix-only matches
    count 70 %.
  * The index is built lazily on the first Search (or by Build) and rebuilt
    automatically when the project's Generation changes. }

interface

uses
  System.SysUtils, System.Generics.Collections,
  CWS.Help.Core.Document, CWS.Help.Core.Project;

type
  /// <summary>Range in TCWSHelpSearchResult.Snippet (0-based).</summary>
  TCWSHelpSearchMatch = record
    StartPos: Integer;
    Length: Integer;
  end;

  TCWSHelpSearchResult = record
    Topic: TCWSHelpTopic;
    Score: Single;
    /// <summary>Id of the heading closest to the best match ('' = top of
    /// the topic); use it as the anchor when opening the topic.</summary>
    Anchor: string;
    /// <summary>Text of that heading ('' for the top section).</summary>
    Heading: string;
    /// <summary>Plain-text excerpt around the first match (U+2026 marks cuts).</summary>
    Snippet: string;
    /// <summary>Matched words inside Snippet, sorted.</summary>
    Matches: TArray<TCWSHelpSearchMatch>;
  end;

  TCWSHelpSearchToken = record
    /// <summary>Folded token text.</summary>
    Text: string;
    /// <summary>0-based position and length in the original text.</summary>
    StartPos: Integer;
    Length: Integer;
  end;

  TCWSHelpSearchIndex = class
  private type
    TField = (sfTitle, sfHeading, sfBody);

    TPosting = record
      Topic: Integer;
      Section: Integer;
      Field: TField;
      Weight: Single;
      Pos: Integer;
      Len: Integer;
    end;

    TSection = record
      Anchor: string;
      Heading: string;
      Text: string;
    end;

    TTopicEntry = record
      Topic: TCWSHelpTopic;
      Sections: TArray<TSection>;
    end;
  private
    FProject: TCWSHelpProject;
    FTerms: TObjectDictionary<string, TList<TPosting>>;
    FSortedTerms: TArray<string>;
    FTopics: TList<TTopicEntry>;
    FBuilt: Boolean;
    FGeneration: Integer;
    FSnippetLength: Integer;
    procedure AddText(ATopic, ASection: Integer; AField: TField; AWeight: Single;
      const AText: string);
    procedure IndexTopic(ATopic: TCWSHelpTopic);
    procedure FindTerms(const ATerm: string; APrefix: Boolean; AList: TList<string>);
    function MakeSnippet(const ASection: TSection; const APostings: TList<TPosting>;
      ASectionIndex: Integer; out AMatches: TArray<TCWSHelpSearchMatch>): string;
  public
    /// <summary>The project is referenced, not owned.</summary>
    constructor Create(AProject: TCWSHelpProject);
    destructor Destroy; override;
    /// <summary>Builds the index now (otherwise done by the first Search).</summary>
    procedure Build;
    /// <summary>Forces a rebuild on the next Search (topic files changed).</summary>
    procedure Invalidate;
    function Search(const AQuery: string; AMaxResults: Integer = 50): TArray<TCWSHelpSearchResult>;
    /// <summary>Splits text into folded word tokens.</summary>
    class function Tokenize(const AText: string): TArray<TCWSHelpSearchToken>; static;
    property Project: TCWSHelpProject read FProject;
    property IsBuilt: Boolean read FBuilt;
    /// <summary>Approximate snippet length in characters (default 160).</summary>
    property SnippetLength: Integer read FSnippetLength write FSnippetLength;
  end;

/// <summary>Lower case + diacritics removed; the result has the same length
/// as AText (one char per char), so offsets map 1:1.</summary>
function CWSHelpFoldText(const AText: string): string;
function CWSHelpFoldChar(AChar: Char): Char;

implementation

uses
  System.Math, System.Character, System.Generics.Defaults;

const
  // U+00C0..U+00FF
  FoldLatin1 =
    'aaaaaaaceeeeiiiidnooooo'#$D7'ouuuuy'#$FE#$DF +
    'aaaaaaaceeeeiiiidnooooo'#$F7'ouuuuy'#$FE'y';
  // U+0100..U+017F
  FoldLatinExtA =
    'aaaaaa' + 'cccccccc' + 'dddd' + 'eeeeeeeeee' + 'gggggggg' + 'hhhh' + 'iiiiiiiiii' +
    'ii' + 'jj' + 'kk' + 'k' + 'llllllllll' + 'nnnnnn' + 'n' + 'nn' + 'oooooo' + 'oo' +
    'rrrrrr' + 'ssssssss' + 'tttttt' + 'uuuuuuuuuuuu' + 'ww' + 'yyy' + 'zzzzzz' + 's';

  TitleWeight = 10;
  BodyWeight = 1;
  PrefixFactor = 0.7;
  HeadingWeights: array[1..6] of Single = (5, 3, 2, 2, 2, 2);
  Ellipsis = #$2026;

function CWSHelpFoldChar(AChar: Char): Char;
begin
  case Ord(AChar) of
    Ord('A')..Ord('Z'):
      Result := Char(Ord(AChar) + 32);
    0..Ord('A') - 1, Ord('Z') + 1..$BF:
      Result := AChar;
    $C0..$FF:
      Result := FoldLatin1[Ord(AChar) - $C0 + 1];
    $100..$17F:
      Result := FoldLatinExtA[Ord(AChar) - $100 + 1];
  else
    if AChar.IsSurrogate then
      Result := AChar
    else
      Result := AChar.ToLower;
  end;
end;

function CWSHelpFoldText(const AText: string): string;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(AText));
  for LIndex := 1 to Length(AText) do
    Result[LIndex] := CWSHelpFoldChar(AText[LIndex]);
end;

function IsWordChar(AChar: Char): Boolean;
begin
  if Ord(AChar) < $80 then
    Result := CharInSet(AChar, ['0'..'9', 'a'..'z', 'A'..'Z', '_'])
  else
    Result := AChar.IsLetterOrDigit or AChar.IsSurrogate;
end;

/// Replaces control characters (line breaks, tabs) by spaces; length preserving.
function FlattenText(const AText: string): string;
var
  LIndex: Integer;
begin
  Result := AText;
  for LIndex := 1 to Length(Result) do
    if Result[LIndex] < ' ' then
      Result[LIndex] := ' ';
end;

{ TCWSHelpSearchIndex }

constructor TCWSHelpSearchIndex.Create(AProject: TCWSHelpProject);
begin
  inherited Create;
  FProject := AProject;
  FTerms := TObjectDictionary<string, TList<TPosting>>.Create([doOwnsValues]);
  FTopics := TList<TTopicEntry>.Create;
  FSnippetLength := 160;
end;

destructor TCWSHelpSearchIndex.Destroy;
begin
  FTopics.Free;
  FTerms.Free;
  inherited;
end;

class function TCWSHelpSearchIndex.Tokenize(const AText: string): TArray<TCWSHelpSearchToken>;
var
  LList: TList<TCWSHelpSearchToken>;
  LIndex, LStart, LLength: Integer;
  LToken: TCWSHelpSearchToken;
begin
  LList := TList<TCWSHelpSearchToken>.Create;
  try
    LLength := Length(AText);
    LIndex := 1;
    while LIndex <= LLength do
    begin
      if not IsWordChar(AText[LIndex]) then
      begin
        Inc(LIndex);
        Continue;
      end;
      LStart := LIndex;
      while (LIndex <= LLength) and IsWordChar(AText[LIndex]) do
        Inc(LIndex);
      LToken.StartPos := LStart - 1;
      LToken.Length := LIndex - LStart;
      LToken.Text := CWSHelpFoldText(Copy(AText, LStart, LToken.Length));
      LList.Add(LToken);
    end;
    Result := LList.ToArray;
  finally
    LList.Free;
  end;
end;

procedure TCWSHelpSearchIndex.Invalidate;
begin
  FBuilt := False;
end;

procedure TCWSHelpSearchIndex.AddText(ATopic, ASection: Integer; AField: TField;
  AWeight: Single; const AText: string);
var
  LToken: TCWSHelpSearchToken;
  LList: TList<TPosting>;
  LPosting: TPosting;
begin
  for LToken in Tokenize(AText) do
  begin
    if not FTerms.TryGetValue(LToken.Text, LList) then
    begin
      LList := TList<TPosting>.Create;
      FTerms.Add(LToken.Text, LList);
    end;
    LPosting.Topic := ATopic;
    LPosting.Section := ASection;
    LPosting.Field := AField;
    LPosting.Weight := AWeight;
    LPosting.Pos := LToken.StartPos;
    LPosting.Len := LToken.Length;
    LList.Add(LPosting);
  end;
end;

procedure TCWSHelpSearchIndex.IndexTopic(ATopic: TCWSHelpTopic);
var
  LDocument: TCWSHelpDocument;
  LSections: TList<TSection>;
  LLevels: TList<Integer>;
  LBuilder: TStringBuilder;
  LEntry: TTopicEntry;
  LTopicIndex, LIndex: Integer;

  procedure CloseSection;
  var
    LSection: TSection;
  begin
    LSection := LSections[LSections.Count - 1];
    LSection.Text := FlattenText(LBuilder.ToString.TrimRight);
    LSections[LSections.Count - 1] := LSection;
    LBuilder.Clear;
  end;

  procedure Append(const AText: string);
  begin
    if AText = '' then
      Exit;
    LBuilder.Append(AText);
    LBuilder.Append(' ');
  end;

  procedure Collect(ANode: TCWSHelpNode);
  var
    LChild: Integer;
    LSection: TSection;
  begin
    case ANode.Kind of
      hnkHeading:
        begin
          CloseSection;
          LSection.Anchor := TCWSHelpHeading(ANode).AnchorId;
          LSection.Heading := FlattenText(ANode.PlainText);
          LSection.Text := '';
          LSections.Add(LSection);
          LLevels.Add(TCWSHelpHeading(ANode).Level);
          Exit;
        end;
      hnkCodeBlock:
        begin
          Append(TCWSHelpCodeBlock(ANode).Code);
          Exit;
        end;
      hnkCallout:
        Append(TCWSHelpCallout(ANode).Title);
    end;
    if (ANode.ChildCount > 0) and ANode.FirstChild.IsInline then
      Append(ANode.PlainText)
    else
      for LChild := 0 to ANode.ChildCount - 1 do
        Collect(ANode.Children[LChild]);
  end;

var
  LFirst: TSection;
begin
  LDocument := FProject.ParseTopic(ATopic);
  if LDocument = nil then
    Exit;
  LSections := TList<TSection>.Create;
  LLevels := TList<Integer>.Create;
  LBuilder := TStringBuilder.Create;
  try
    LFirst := Default(TSection);
    LSections.Add(LFirst);
    LLevels.Add(0);
    Collect(LDocument);
    CloseSection;
    LEntry.Topic := ATopic;
    LEntry.Sections := LSections.ToArray;
    LTopicIndex := FTopics.Count;
    FTopics.Add(LEntry);
    AddText(LTopicIndex, 0, sfTitle, TitleWeight, ATopic.Title);
    for LIndex := 0 to High(LEntry.Sections) do
    begin
      if LLevels[LIndex] > 0 then
        AddText(LTopicIndex, LIndex, sfHeading, HeadingWeights[EnsureRange(LLevels[LIndex], 1, 6)],
          LEntry.Sections[LIndex].Heading);
      AddText(LTopicIndex, LIndex, sfBody, BodyWeight, LEntry.Sections[LIndex].Text);
    end;
  finally
    LBuilder.Free;
    LLevels.Free;
    LSections.Free;
    LDocument.Free;
  end;
end;

procedure TCWSHelpSearchIndex.Build;
var
  LIndex: Integer;
begin
  FTerms.Clear;
  FTopics.Clear;
  FSortedTerms := nil;
  for LIndex := 0 to FProject.TopicCount - 1 do
    if FProject.Topics[LIndex].HasContent then
      IndexTopic(FProject.Topics[LIndex]);
  FSortedTerms := FTerms.Keys.ToArray;
  TArray.Sort<string>(FSortedTerms, TStringComparer.Ordinal);
  FGeneration := FProject.Generation;
  FBuilt := True;
end;

procedure TCWSHelpSearchIndex.FindTerms(const ATerm: string; APrefix: Boolean; AList: TList<string>);
var
  LLow, LHigh, LMid: Integer;
begin
  AList.Clear;
  if not APrefix then
  begin
    if FTerms.ContainsKey(ATerm) then
      AList.Add(ATerm);
    Exit;
  end;
  // first term >= ATerm
  LLow := 0;
  LHigh := Length(FSortedTerms);
  while LLow < LHigh do
  begin
    LMid := (LLow + LHigh) div 2;
    if CompareStr(FSortedTerms[LMid], ATerm) < 0 then
      LLow := LMid + 1
    else
      LHigh := LMid;
  end;
  while (LLow < Length(FSortedTerms)) and FSortedTerms[LLow].StartsWith(ATerm) do
  begin
    AList.Add(FSortedTerms[LLow]);
    Inc(LLow);
  end;
end;

function TCWSHelpSearchIndex.MakeSnippet(const ASection: TSection;
  const APostings: TList<TPosting>; ASectionIndex: Integer;
  out AMatches: TArray<TCWSHelpSearchMatch>): string;
var
  LText: string;
  LFirst, LStart, LEnd, LShift: Integer;
  LPosting: TPosting;
  LMatches: TList<TCWSHelpSearchMatch>;
  LMatch: TCWSHelpSearchMatch;
begin
  LText := ASection.Text;
  AMatches := nil;
  LFirst := -1;
  for LPosting in APostings do
    if (LPosting.Section = ASectionIndex) and (LPosting.Field = sfBody) and
      ((LFirst < 0) or (LPosting.Pos < LFirst)) then
      LFirst := LPosting.Pos;
  if LFirst < 0 then
    LStart := 0
  else
    LStart := Max(0, LFirst - FSnippetLength div 4);
  // move the start to a word boundary
  if LStart > 0 then
  begin
    while (LStart < LFirst) and (LText[LStart] <> ' ') do
      Inc(LStart);
    while (LStart < Length(LText)) and (LText[LStart + 1] = ' ') do
      Inc(LStart);
  end;
  LEnd := Min(Length(LText), LStart + FSnippetLength);
  if LEnd < Length(LText) then
  begin
    while (LEnd > LStart + FSnippetLength div 2) and (LText[LEnd + 1] <> ' ') do
      Dec(LEnd);
  end;
  Result := Copy(LText, LStart + 1, LEnd - LStart).TrimRight;
  LShift := 0;
  if LStart > 0 then
  begin
    Result := Ellipsis + Result;
    LShift := 1;
  end;
  if LEnd < Length(LText) then
    Result := Result + Ellipsis;
  LMatches := TList<TCWSHelpSearchMatch>.Create;
  try
    for LPosting in APostings do
      if (LPosting.Section = ASectionIndex) and (LPosting.Field = sfBody) and
        (LPosting.Pos >= LStart) and (LPosting.Pos + LPosting.Len <= LEnd) then
      begin
        LMatch.StartPos := LPosting.Pos - LStart + LShift;
        LMatch.Length := LPosting.Len;
        LMatches.Add(LMatch);
      end;
    LMatches.Sort(TComparer<TCWSHelpSearchMatch>.Construct(
      function(const A, B: TCWSHelpSearchMatch): Integer
      begin
        Result := A.StartPos - B.StartPos;
      end));
    AMatches := LMatches.ToArray;
  finally
    LMatches.Free;
  end;
end;

function TCWSHelpSearchIndex.Search(const AQuery: string; AMaxResults: Integer): TArray<TCWSHelpSearchResult>;
var
  LQueryTokens: TArray<TCWSHelpSearchToken>;
  LTerms, LMatched: TList<string>;
  LWeights: TArray<TArray<Single>>;
  LDocCount: TArray<Integer>;
  LTermIndex, LTopic, LSection, LBest, LBestCount: Integer;
  LPrefix, LAll: Boolean;
  LKey: string;
  LPosting: TPosting;
  LFactor, LScore, LBestWeight: Single;
  LResults: TList<TCWSHelpSearchResult>;
  LResult: TCWSHelpSearchResult;
  // per topic: postings of all query terms, and the term each belongs to
  LTopicPostings: TObjectDictionary<Integer, TList<TPosting>>;
  LTopicTerms: TObjectDictionary<Integer, TList<Integer>>;
  LPostings: TList<TPosting>;
  LPostingTerms: TList<Integer>;
  LSectionTerms: TArray<Integer>;
  LSectionWeight: TArray<Single>;
  LSectionSeen: TArray<TArray<Boolean>>;
  LEntry: TTopicEntry;
  LIndex: Integer;
begin
  Result := nil;
  if FProject = nil then
    Exit;
  if not FBuilt or (FGeneration <> FProject.Generation) then
    Build;
  LQueryTokens := Tokenize(AQuery);
  if Length(LQueryTokens) = 0 then
    Exit;
  LTerms := TList<string>.Create;
  LMatched := TList<string>.Create;
  LResults := TList<TCWSHelpSearchResult>.Create;
  LTopicPostings := TObjectDictionary<Integer, TList<TPosting>>.Create([doOwnsValues]);
  LTopicTerms := TObjectDictionary<Integer, TList<Integer>>.Create([doOwnsValues]);
  try
    for LTermIndex := 0 to High(LQueryTokens) do
      if not LTerms.Contains(LQueryTokens[LTermIndex].Text) then
        LTerms.Add(LQueryTokens[LTermIndex].Text);
    // the last term is a prefix unless the query ends with a separator
    LPrefix := IsWordChar(AQuery[Length(AQuery)]);
    SetLength(LWeights, LTerms.Count);
    SetLength(LDocCount, LTerms.Count);
    for LTermIndex := 0 to LTerms.Count - 1 do
    begin
      SetLength(LWeights[LTermIndex], FTopics.Count);
      FindTerms(LTerms[LTermIndex], LPrefix and (LTermIndex = LTerms.Count - 1), LMatched);
      for LKey in LMatched do
      begin
        if LKey = LTerms[LTermIndex] then
          LFactor := 1
        else
          LFactor := PrefixFactor;
        for LPosting in FTerms[LKey] do
        begin
          if LWeights[LTermIndex][LPosting.Topic] = 0 then
            Inc(LDocCount[LTermIndex]);
          LWeights[LTermIndex][LPosting.Topic] := LWeights[LTermIndex][LPosting.Topic] +
            LPosting.Weight * LFactor;
          if not LTopicPostings.TryGetValue(LPosting.Topic, LPostings) then
          begin
            LPostings := TList<TPosting>.Create;
            LTopicPostings.Add(LPosting.Topic, LPostings);
            LPostingTerms := TList<Integer>.Create;
            LTopicTerms.Add(LPosting.Topic, LPostingTerms);
          end
          else
            LPostingTerms := LTopicTerms[LPosting.Topic];
          LPostings.Add(LPosting);
          LPostingTerms.Add(LTermIndex);
        end;
      end;
      if LDocCount[LTermIndex] = 0 then
        Exit; // AND: a term without hits -> no results
    end;

    for LTopic := 0 to FTopics.Count - 1 do
    begin
      LAll := True;
      LScore := 0;
      for LTermIndex := 0 to LTerms.Count - 1 do
      begin
        if LWeights[LTermIndex][LTopic] <= 0 then
        begin
          LAll := False;
          Break;
        end;
        LScore := LScore + Ln(1 + LWeights[LTermIndex][LTopic]) *
          Ln(1 + FTopics.Count / LDocCount[LTermIndex]);
      end;
      if not LAll then
        Continue;
      LEntry := FTopics[LTopic];
      LPostings := LTopicPostings[LTopic];
      LPostingTerms := LTopicTerms[LTopic];
      // best section: most distinct terms, then highest weight
      SetLength(LSectionTerms, Length(LEntry.Sections));
      SetLength(LSectionWeight, Length(LEntry.Sections));
      SetLength(LSectionSeen, Length(LEntry.Sections));
      for LSection := 0 to High(LEntry.Sections) do
      begin
        LSectionTerms[LSection] := 0;
        LSectionWeight[LSection] := 0;
        LSectionSeen[LSection] := nil;
        SetLength(LSectionSeen[LSection], LTerms.Count);
      end;
      for LIndex := 0 to LPostings.Count - 1 do
      begin
        LPosting := LPostings[LIndex];
        if LPosting.Field = sfTitle then
          Continue;
        LTermIndex := LPostingTerms[LIndex];
        if not LSectionSeen[LPosting.Section][LTermIndex] then
        begin
          LSectionSeen[LPosting.Section][LTermIndex] := True;
          Inc(LSectionTerms[LPosting.Section]);
        end;
        LSectionWeight[LPosting.Section] := LSectionWeight[LPosting.Section] + LPosting.Weight;
      end;
      LBest := 0;
      LBestCount := -1;
      LBestWeight := -1;
      for LSection := 0 to High(LEntry.Sections) do
        if (LSectionTerms[LSection] > LBestCount) or
          ((LSectionTerms[LSection] = LBestCount) and (LSectionWeight[LSection] > LBestWeight)) then
        begin
          LBest := LSection;
          LBestCount := LSectionTerms[LSection];
          LBestWeight := LSectionWeight[LSection];
        end;
      LResult := Default(TCWSHelpSearchResult);
      LResult.Topic := LEntry.Topic;
      LResult.Score := LScore;
      LResult.Anchor := LEntry.Sections[LBest].Anchor;
      LResult.Heading := LEntry.Sections[LBest].Heading;
      LResult.Snippet := MakeSnippet(LEntry.Sections[LBest], LPostings, LBest, LResult.Matches);
      LResults.Add(LResult);
    end;

    LResults.Sort(TComparer<TCWSHelpSearchResult>.Construct(
      function(const A, B: TCWSHelpSearchResult): Integer
      begin
        Result := CompareValue(B.Score, A.Score);
        if Result = 0 then
          Result := A.Topic.Index - B.Topic.Index;
      end));
    if (AMaxResults > 0) and (LResults.Count > AMaxResults) then
      LResults.Count := AMaxResults;
    Result := LResults.ToArray;
  finally
    LTopicTerms.Free;
    LTopicPostings.Free;
    LResults.Free;
    LMatched.Free;
    LTerms.Free;
  end;
end;

end.
