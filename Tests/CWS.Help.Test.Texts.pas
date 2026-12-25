unit CWS.Help.Test.Texts;

{ Texts of the containers and the help window: languages, own texts, streaming,
  plural forms and the pages about missing content. }

interface

uses
  CWS.Help.Test.Framework;

procedure RegisterTextsTests(ARunner: TTestRunner);

implementation

uses
  System.SysUtils, System.Classes, System.TypInfo, System.IOUtils,
  CWS.Help.Core.Texts, CWS.Help.Core.Content, CWS.Help.Core.Project,
  CWS.Help.Test.Project;

type
  TTextsOwner = class(TComponent)
  private
    FTexts: TCWSHelpTexts;
    procedure SetTexts(AValue: TCWSHelpTexts);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Texts: TCWSHelpTexts read FTexts write SetTexts;
  end;

  TChangeCounter = class
  private
    FCount: Integer;
  public
    procedure Changed(Sender: TObject);
    property Count: Integer read FCount;
  end;

constructor TTextsOwner.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FTexts := TCWSHelpTexts.Create(Self);
end;

destructor TTextsOwner.Destroy;
begin
  FTexts.Free;
  inherited;
end;

procedure TTextsOwner.SetTexts(AValue: TCWSHelpTexts);
begin
  FTexts.Assign(AValue);
end;

procedure TChangeCounter.Changed(Sender: TObject);
begin
  Inc(FCount);
end;

/// <summary>Names of the published texts.</summary>
function TextNames: TArray<string>;
var
  LList: PPropList;
  LCount, LIndex: Integer;
begin
  Result := nil;
  LCount := GetPropList(TypeInfo(TCWSHelpTexts), [tkUString], nil);
  GetMem(LList, LCount * SizeOf(Pointer));
  try
    GetPropList(TypeInfo(TCWSHelpTexts), [tkUString], LList);
    for LIndex := 0 to LCount - 1 do
      Result := Result + [string(LList[LIndex].Name)];
  finally
    FreeMem(LList);
  end;
end;

function Placeholders(const AText: string): Integer;
begin
  Result := Length(AText.Split(['%'])) - 1;
end;

procedure TestLanguages;
var
  LEnglish, LPolish: TCWSHelpTexts;
  LName, LText: string;
begin
  LPolish := nil;
  LEnglish := TCWSHelpTexts.Create;
  try
    LPolish := TCWSHelpTexts.Create;
    LPolish.Language := hlgPolish;
    Check(LEnglish.Language = hlgEnglish, 'English is the default');
    CheckEquals(35, Length(TextNames), 'number of texts');
    for LName in TextNames do
    begin
      LText := GetStrProp(LPolish, LName);
      Check(GetStrProp(LEnglish, LName) <> '', 'English ' + LName);
      Check(LText <> '', 'Polish ' + LName);
      Check(LText <> GetStrProp(LEnglish, LName), 'translated ' + LName);
      if LName = 'ResultCount' then
        CheckEquals(3, Placeholders(LText), 'three forms with a number')
      else
        CheckEquals(Placeholders(GetStrProp(LEnglish, LName)), Placeholders(LText),
          'placeholders of ' + LName);
    end;
    // each text is in its own row of the table
    CheckEquals('Help', LEnglish.WindowCaption, 'first text');
    CheckEquals('Contents', LEnglish.Contents, 'Contents');
    CheckEquals('Next', LEnglish.NextButton, 'NextButton');
    CheckEquals('No results', LEnglish.NoResults, 'NoResults');
    CheckEquals('Help from a resource', LEnglish.ResourceTitle, 'ResourceTitle');
    CheckEquals('Undo', LEnglish.EditCommandText(hecUndo), 'first menu command');
    CheckEquals('Delete', LEnglish.EditCommandText(hecDelete), 'menu command Delete');
    CheckEquals(LPolish.SelectAll, LPolish.EditCommandText(hecSelectAll), 'last menu command');
    CheckEquals('Wklej', LPolish.Paste, 'Polish menu command');
    CheckEquals('Spis tre'#$015B'ci', LPolish.Contents, 'Polish letters');
    CheckEquals('Back (Alt+Left)', LEnglish.BackHint, 'BackHint');
    CheckEquals('Forward (Alt+Right)', LEnglish.ForwardHint, 'ForwardHint');
    CheckEquals('Wstecz (Alt+Strza'#$0142'ka w lewo)', LPolish.BackHint, 'Polish BackHint');
    LEnglish.Language := hlgSystem;
    Check(LEnglish.ActiveLanguage = CWSHelpSystemLanguage, 'language of the system');
    Check(CWSHelpSystemLanguage in [hlgEnglish, hlgPolish], 'a real language');
    Check(LEnglish.Contents <> '', 'text of the system language');
  finally
    LPolish.Free;
    LEnglish.Free;
  end;
end;

procedure TestOwnTexts;
var
  LTexts, LOther: TCWSHelpTexts;
  LCounter: TChangeCounter;
begin
  LOther := nil;
  LCounter := nil;
  LTexts := TCWSHelpTexts.Create;
  try
    LOther := TCWSHelpTexts.Create;
    LCounter := TChangeCounter.Create;
    LTexts.OnChange := LCounter.Changed;
    LTexts.Contents := 'Topics';
    CheckEquals('Topics', LTexts.Contents, 'own text');
    CheckEquals('Search', LTexts.Search, 'the others stay');
    LTexts.Language := hlgPolish;
    CheckEquals('Topics', LTexts.Contents, 'own text in another language');
    CheckEquals('Szukaj', LTexts.Search, 'text of the other language');
    CheckEquals(2, LCounter.Count, 'one event for each change');
    LTexts.Contents := 'Topics';
    LTexts.Language := hlgPolish;
    LTexts.Search := '';
    CheckEquals(2, LCounter.Count, 'nothing changed');

    LOther.Search := 'Find';
    LOther.Assign(LTexts);
    CheckEquals('Topics', LOther.Contents, 'own text assigned');
    CheckEquals('Szukaj', LOther.Search, 'own text of the target is gone');
    LOther.Language := hlgEnglish;
    CheckEquals('Search', LOther.Search, 'a language text does not become an own one');

    LTexts.Contents := '';
    CheckEquals('Spis tre'#$015B'ci', LTexts.Contents, 'back to the language');
    CheckEquals(3, LCounter.Count, 'event for that');
    LTexts.BeginUpdate;
    LTexts.Language := hlgEnglish;
    LTexts.Home := 'Start';
    CheckEquals(3, LCounter.Count, 'inside an update');
    LTexts.EndUpdate;
    CheckEquals(4, LCounter.Count, 'one event for the update');
    LTexts.Assign(LOther);
    CheckEquals(5, LCounter.Count, 'one event for Assign');
    LTexts.Assign(LOther);
    CheckEquals(5, LCounter.Count, 'no event for the same texts');
  finally
    LCounter.Free;
    LOther.Free;
    LTexts.Free;
  end;
end;

procedure TestTextStreaming;
var
  LSource, LTarget: TTextsOwner;
  LStream: TMemoryStream;
  LLines: TStringList;

  procedure Write;
  var
    LText: TMemoryStream;
  begin
    LStream.Clear;
    LStream.WriteComponent(LSource);
    LStream.Position := 0;
    LText := TMemoryStream.Create;
    try
      ObjectBinaryToText(LStream, LText);
      LText.Position := 0;
      LLines.LoadFromStream(LText);
    finally
      LText.Free;
    end;
    LStream.Position := 0;
  end;

begin
  LTarget := nil;
  LStream := nil;
  LLines := nil;
  LSource := TTextsOwner.Create(nil);
  try
    LTarget := TTextsOwner.Create(nil);
    LStream := TMemoryStream.Create;
    LLines := TStringList.Create;
    Write;
    CheckEquals(2, LLines.Count, 'defaults are not stored');
    LSource.Texts.Language := hlgPolish;
    Write;
    CheckEquals(3, LLines.Count, 'the language only');
    CheckEquals('Texts.Language = hlgPolish', Trim(LLines[1]), 'language');
    LSource.Texts.Search := 'Lupa '#$0142;
    LSource.Texts.NoContentText := 'Nic';
    Write;
    CheckEquals(5, LLines.Count, 'the language and two own texts');
    LStream.ReadComponent(LTarget);
    Check(LTarget.Texts.Language = hlgPolish, 'language read');
    CheckEquals('Lupa '#$0142, LTarget.Texts.Search, 'own text read');
    CheckEquals('Nic', LTarget.Texts.NoContentText, 'second own text read');
    CheckEquals('Dalej', LTarget.Texts.Forward, 'other texts');
  finally
    LLines.Free;
    LStream.Free;
    LTarget.Free;
    LSource.Free;
  end;
end;

procedure TestResultCount;
var
  LTexts: TCWSHelpTexts;

  function Forms(const ACounts: array of Integer): string;
  var
    LCount: Integer;
  begin
    Result := '';
    for LCount in ACounts do
      Result := Result + LTexts.ResultCountText(LCount) + ';';
  end;

begin
  LTexts := TCWSHelpTexts.Create;
  try
    CheckEquals('0 results;1 result;2 results;21 results;', Forms([0, 1, 2, 21]), 'English');
    LTexts.Language := hlgPolish;
    CheckEquals('1 wynik;2 wyniki;4 wyniki;22 wyniki;34 wyniki;102 wyniki;',
      Forms([1, 2, 4, 22, 34, 102]), 'Polish, first two forms');
    LTexts.ResultCount := 'a%d|b%d|c%d';
    CheckEquals('c0;c5;c11;c12;c14;c21;c25;c100;c101;c112;',
      Forms([0, 5, 11, 12, 14, 21, 25, 100, 101, 112]), 'Polish, third form');
    LTexts.ResultCount := 'Results: %d';
    CheckEquals('Results: 1;Results: 7;', Forms([1, 7]), 'one form');
    LTexts.ResultCount := '%s found';
    CheckEquals('%s found;', Forms([3]), 'wrong text without an exception');
  finally
    LTexts.Free;
  end;
end;

procedure TestPages;
var
  LTexts: TCWSHelpTexts;
  LProject: TCWSHelpProject;
  LPage: TCWSHelpPage;
  LFolder, LTitle, LText: string;
begin
  LProject := nil;
  LTexts := TCWSHelpTexts.Create;
  try
    LTexts.GetPage(hpgNotFound, 'C:\a%s', LTitle, LText);
    CheckEquals('Help content not found', LTitle, 'title');
    CheckEquals('The path `C:\a%s` does not exist.', LText, 'text with the path');
    LTexts.GetPage(hpgLoadError, 'Bad file', LTitle, LText);
    CheckEquals('Bad file', LText, 'message of the exception');
    LTexts.Language := hlgPolish;
    for LPage := Succ(hpgNone) to High(TCWSHelpPage) do
    begin
      LTexts.GetPage(LPage, 'x', LTitle, LText);
      Check((LTitle <> '') and (LText <> ''), 'page ' + IntToStr(Ord(LPage)));
      Check(Pos('%s', LText) = 0, 'argument of page ' + IntToStr(Ord(LPage)));
    end;

    LFolder := TPath.Combine(TPath.GetTempPath, TPath.GetGUIDFileName);
    LProject := TCWSHelpProject.CreateFromPath(LFolder);
    Check(CWSHelpEmptyPage(LProject, LText) = hpgNotFound, 'missing folder');
    CheckEquals(LFolder, LText, 'its path');
    TDirectory.CreateDirectory(LFolder);
    try
      Check(CWSHelpEmptyPage(LProject, LText) = hpgNoTopics, 'folder without topics');
      CheckEquals('', LText, 'no path');
    finally
      TDirectory.Delete(LFolder);
    end;
    FreeAndNil(LProject);
    LProject := TCWSHelpProject.Create(TCWSHelpContentSource(
      CreateMemoryZipSource(['readme.txt', 'x'])));
    LProject.Load;
    Check(CWSHelpEmptyPage(LProject, LText) = hpgNoTopics, 'archive without topics');
  finally
    LProject.Free;
    LTexts.Free;
  end;
end;

procedure RegisterTextsTests(ARunner: TTestRunner);
begin
  ARunner.Add('Texts.Languages', TestLanguages);
  ARunner.Add('Texts.OwnTexts', TestOwnTexts);
  ARunner.Add('Texts.Streaming', TestTextStreaming);
  ARunner.Add('Texts.ResultCount', TestResultCount);
  ARunner.Add('Texts.Pages', TestPages);
end;

end.
