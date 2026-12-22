unit CWS.Help.Test.Search;

{ Full-text search: folding, tokenizing, ranking, AND, prefix, diacritics,
  anchors and snippets. }

interface

uses
  CWS.Help.Test.Framework;

procedure RegisterSearchTests(ARunner: TTestRunner);

implementation

uses
  System.SysUtils,
  CWS.Help.Core.Content, CWS.Help.Core.Project, CWS.Help.Core.Search,
  CWS.Help.Test.Project;

const
  // Polish sample: "Lodz jest miastem. Ges i zolw." with diacritics
  PolishText = #$0141#$00F3'd'#$017A' jest miastem. G'#$0119#$015B' i '#$017C#$00F3#$0142'w.';

function CreateSearchProject: TCWSHelpProject;
begin
  Result := TCWSHelpProject.Create(TCWSHelpContentSource(CreateMemoryZipSource([
    'install.md', '# Installation'#10'Run the setup program.'#10#10 +
      '## Requirements {#req}'#10'You need Windows and a database server.',
    'db.md', '# Database'#10'Configure the database connection. The database name is stored ' +
      'in the INI file.'#10#10'## Polski {#pl}'#10 + PolishText,
    'misc.md', '# Misc'#10'Nothing about databases here.'#10#10'```pascal'#10'Writeln(Code);'#10'```',
    'long.md', '# Long'#10 + StringOfChar('x', 0) +
      'Lorem ipsum dolor sit amet consectetur adipiscing elit sed do eiusmod tempor incididunt ' +
      'ut labore et dolore magna aliqua. Ut enim ad minim veniam quis nostrud exercitation ' +
      'ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in ' +
      'reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur ' +
      'sint occaecat cupidatat non proident sunt in culpa qui officia deserunt mollit anim id ' +
      'est laborum. Special keyword zebra appears here at the end of a very long paragraph ' +
      'followed by more filler words to make sure that the snippet is cut on both sides of it.'])),
    True);
  try
    Result.Load;
  except
    Result.Free;
    raise;
  end;
end;

function Ids(const AResults: TArray<TCWSHelpSearchResult>): string;
var
  LResult: TCWSHelpSearchResult;
begin
  Result := '';
  for LResult in AResults do
    Result := Result + LResult.Topic.Id + ' ';
  Result := Result.TrimRight;
end;

procedure TestFold;
begin
  CheckEquals('zolw ae lodz', CWSHelpFoldText(#$017B#$00D3#$0141'W '#$0104#$0119' '#$0141#$00F3'd'#$017A),
    'Polish');
  CheckEquals('creme brulee', CWSHelpFoldText('Cr'#$00E8'me Br'#$00FB'l'#$00E9'e'), 'French');
  CheckEquals(#$0434#$043E#$043C, CWSHelpFoldText(#$0414#$043E#$043C), 'Cyrillic lower case');
  CheckEquals(5, Length(CWSHelpFoldText('ABC'#$00DF'!')), 'length preserved');
end;

procedure TestTokenize;
var
  LTokens: TArray<TCWSHelpSearchToken>;
begin
  LTokens := TCWSHelpSearchIndex.Tokenize('Hello, W'#$00F6'rld_2 -x');
  CheckEquals(3, Length(LTokens), 'count');
  CheckEquals('hello', LTokens[0].Text, 'folded');
  CheckEquals('world_2', LTokens[1].Text, 'unicode + underscore');
  CheckEquals(7, LTokens[1].StartPos, 'position');
  CheckEquals(7, LTokens[1].Length, 'length');
  CheckEquals('x', LTokens[2].Text, 'third');
end;

procedure TestRanking;
var
  LProject: TCWSHelpProject;
  LIndex: TCWSHelpSearchIndex;
  LResults: TArray<TCWSHelpSearchResult>;
begin
  LProject := CreateSearchProject;
  LIndex := TCWSHelpSearchIndex.Create(LProject);
  try
    Check(not LIndex.IsBuilt, 'lazy');
    LResults := LIndex.Search('database ');
    Check(LIndex.IsBuilt, 'built on first search');
    CheckEquals('db install', Ids(LResults), 'title match ranks first, exact only');
    Check(LResults[0].Score > LResults[1].Score, 'scores descending');
    LResults := LIndex.Search('database');
    CheckEquals('db install misc', Ids(LResults), 'last term as prefix');
    CheckEquals('install', Ids(LIndex.Search('setup')), 'body word');
    CheckEquals('misc', Ids(LIndex.Search('writeln')), 'code block text indexed');
    CheckEquals(0, Length(LIndex.Search('')), 'empty query');
    CheckEquals(0, Length(LIndex.Search('  ,; ')), 'no words');
    CheckEquals(1, Length(LIndex.Search('database', 1)), 'max results');
  finally
    LIndex.Free;
    LProject.Free;
  end;
end;

procedure TestAndPrefix;
var
  LProject: TCWSHelpProject;
  LIndex: TCWSHelpSearchIndex;
begin
  LProject := CreateSearchProject;
  LIndex := TCWSHelpSearchIndex.Create(LProject);
  try
    CheckEquals('install', Ids(LIndex.Search('database windows')), 'AND');
    CheckEquals('', Ids(LIndex.Search('database nothingatall')), 'AND without match');
    CheckEquals('install', Ids(LIndex.Search('INSTAL')), 'prefix, case-insensitive');
    CheckEquals('', Ids(LIndex.Search('instal ')), 'no prefix after trailing space');
    CheckEquals('', Ids(LIndex.Search('instal windows')), 'only the last term is a prefix');
    CheckEquals('install', Ids(LIndex.Search('windows instal')), 'last term prefix');
  finally
    LIndex.Free;
    LProject.Free;
  end;
end;

procedure TestDiacritics;
var
  LProject: TCWSHelpProject;
  LIndex: TCWSHelpSearchIndex;
  LResults: TArray<TCWSHelpSearchResult>;
begin
  LProject := CreateSearchProject;
  LIndex := TCWSHelpSearchIndex.Create(LProject);
  try
    LResults := LIndex.Search('lodz');
    CheckEquals('db', Ids(LResults), 'ASCII query finds accented word');
    CheckEquals('pl', LResults[0].Anchor, 'nearest heading anchor');
    CheckEquals('Polski', LResults[0].Heading, 'heading text');
    CheckEquals('db', Ids(LIndex.Search(#$0141#$00D3'D'#$0179)), 'upper-case accented query');
    CheckEquals('db', Ids(LIndex.Search('zolw')), 'zolw');
    CheckEquals('db', Ids(LIndex.Search('g'#$0119)), 'accented prefix');
  finally
    LIndex.Free;
    LProject.Free;
  end;
end;

procedure TestSnippet;
var
  LProject: TCWSHelpProject;
  LIndex: TCWSHelpSearchIndex;
  LResults: TArray<TCWSHelpSearchResult>;
  LResult: TCWSHelpSearchResult;
  LMatch: TCWSHelpSearchMatch;
begin
  LProject := CreateSearchProject;
  LIndex := TCWSHelpSearchIndex.Create(LProject);
  try
    LResults := LIndex.Search('windows');
    CheckEquals(1, Length(LResults), 'one result');
    LResult := LResults[0];
    CheckEquals('req', LResult.Anchor, 'anchor');
    CheckEquals('Requirements', LResult.Heading, 'heading');
    CheckEquals('You need Windows and a database server.', LResult.Snippet, 'short snippet');
    CheckEquals(1, Length(LResult.Matches), 'one match');
    CheckEquals('Windows', Copy(LResult.Snippet, LResult.Matches[0].StartPos + 1,
      LResult.Matches[0].Length), 'match range');

    LResult := LIndex.Search('database ')[0];
    CheckEquals('Database', LResult.Heading, 'H1 section');
    CheckEquals(2, Length(LResult.Matches), 'two matches in snippet');
    for LMatch in LResult.Matches do
      CheckEquals('database', Copy(LResult.Snippet, LMatch.StartPos + 1, LMatch.Length), 'match text');

    LResult := LIndex.Search('zeb')[0];
    Check(LResult.Snippet.StartsWith(#$2026), 'leading ellipsis');
    Check(LResult.Snippet.EndsWith(#$2026), 'trailing ellipsis');
    Check(Length(LResult.Snippet) <= LIndex.SnippetLength + 2, 'snippet length');
    CheckEquals(1, Length(LResult.Matches), 'prefix match');
    CheckEquals('zebra', Copy(LResult.Snippet, LResult.Matches[0].StartPos + 1,
      LResult.Matches[0].Length), 'whole word highlighted');
    Check(LResult.Snippet[2] <> ' ', 'starts at a word');
  finally
    LIndex.Free;
    LProject.Free;
  end;
end;

procedure TestRebuildOnReload;
var
  LProject: TCWSHelpProject;
  LIndex: TCWSHelpSearchIndex;
begin
  LProject := CreateSearchProject;
  LIndex := TCWSHelpSearchIndex.Create(LProject);
  try
    CheckEquals('install', Ids(LIndex.Search('windows')), 'before');
    LProject.LoadFromJSON('{"topics": [{"id": "db"}]}');
    CheckEquals('', Ids(LIndex.Search('windows')), 'index rebuilt after reload');
    CheckEquals('db', Ids(LIndex.Search('database')), 'only remaining topic');
  finally
    LIndex.Free;
    LProject.Free;
  end;
end;

procedure TestSampleSearch;
var
  LProject: TCWSHelpProject;
  LIndex: TCWSHelpSearchIndex;
  LResults: TArray<TCWSHelpSearchResult>;
begin
  LProject := TCWSHelpProject.CreateFromPath(SampleContentDir);
  LIndex := TCWSHelpSearchIndex.Create(LProject);
  try
    LResults := LIndex.Search('requirements');
    Check(Length(LResults) > 0, 'found');
    CheckEquals('install', LResults[0].Topic.Id, 'install first');
    CheckEquals('requirements', LResults[0].Anchor, 'anchor');
  finally
    LIndex.Free;
    LProject.Free;
  end;
end;

procedure RegisterSearchTests(ARunner: TTestRunner);
begin
  ARunner.Add('Search.Fold', TestFold);
  ARunner.Add('Search.Tokenize', TestTokenize);
  ARunner.Add('Search.Ranking', TestRanking);
  ARunner.Add('Search.AndPrefix', TestAndPrefix);
  ARunner.Add('Search.Diacritics', TestDiacritics);
  ARunner.Add('Search.Snippet', TestSnippet);
  ARunner.Add('Search.RebuildOnReload', TestRebuildOnReload);
  ARunner.Add('Search.Samples', TestSampleSearch);
end;

end.
