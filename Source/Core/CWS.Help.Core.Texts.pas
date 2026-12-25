unit CWS.Help.Core.Texts;

{ The texts of the help window and of the containers (VCL and FMX): captions,
  prompts, hints, counts and the pages shown in place of missing content.

  TCWSHelpTexts holds them in English and Polish; each one can be replaced. A
  text with %s gets a name there, ResultCount its number for %d. RTL only.

  Another language: add it to TCWSHelpLanguage, a column to TextTable and its
  key names to KeyNames. An application can do without: it sets all texts. }

interface

uses
  System.Classes,
  CWS.Help.Core.Project;

type
  /// <summary>Language of the texts. System = Polish on a system with a Polish user
  /// interface, else English.</summary>
  TCWSHelpLanguage = (hlgEnglish, hlgPolish, hlgSystem);

  /// <summary>Pages of the containers in place of a topic.</summary>
  TCWSHelpPage = (hpgNone, hpgNotFound, hpgLoadError, hpgNoTopics, hpgTopicNotFound,
    hpgTopicEmpty, hpgNoContent, hpgResource);

  /// <summary>Commands of the context menu of the edits.</summary>
  TCWSHelpEditCommand = (hecUndo, hecCut, hecCopy, hecPaste, hecDelete, hecSelectAll);
  TCWSHelpEditCommands = set of TCWSHelpEditCommand;

  /// <summary>The texts the containers and the help window show. A text that was
  /// assigned replaces the one of Language, '' brings that back. Changes at run time
  /// take effect at once.</summary>
  TCWSHelpTexts = class(TPersistent)
  private type
    TTextId = (tidWindowCaption, tidContents, tidSearch, tidFindInTopic, tidSearchAllTopics,
      tidBack, tidForward, tidHome, tidPreviousTopic, tidNextTopic, tidPreviousButton,
      tidNextButton, tidFindNext, tidFindPrevious, tidNoMatches, tidNoResults, tidResultCount,
      tidUndo, tidCut, tidCopy, tidPaste, tidDelete, tidSelectAll,
      tidNotFoundTitle, tidNotFoundText, tidLoadErrorTitle, tidNoTopicsTitle, tidNoTopicsText,
      tidTopicNotFoundTitle, tidTopicNotFoundText, tidTopicEmptyText, tidNoContentTitle,
      tidNoContentText, tidResourceTitle, tidResourceText);
  private
    FOwner: TPersistent;
    FUpdateCount: Integer;
    FChanged: Boolean;
    FLanguage: TCWSHelpLanguage;
    FActiveLanguage: TCWSHelpLanguage;
    FOwn: array[TTextId] of string;
    FOnChange: TNotifyEvent;
    procedure SetLanguage(AValue: TCWSHelpLanguage);
    function GetText(AIndex: Integer): string;
    procedure SetText(AIndex: Integer; const AValue: string);
    function IsOwn(AIndex: Integer): Boolean;
  protected
    function GetOwner: TPersistent; override;
    procedure Changed; virtual;
  public
    /// <summary>AOwner is the component that publishes the texts (for the Object
    /// Inspector); it does not free them.</summary>
    constructor Create(AOwner: TPersistent = nil);
    procedure Assign(ASource: TPersistent); override;
    /// <summary>Several changes with one OnChange (at the last EndUpdate, only when
    /// something has changed).</summary>
    procedure BeginUpdate;
    procedure EndUpdate;
    /// <summary>Back and Forward with the key that does the same.</summary>
    function BackHint: string;
    function ForwardHint: string;
    /// <summary>Undo, Cut, Copy, Paste, Delete or SelectAll.</summary>
    function EditCommandText(ACommand: TCWSHelpEditCommand): string;
    /// <summary>ResultCount for ACount results.</summary>
    function ResultCountText(ACount: Integer): string;
    /// <summary>Heading and text (Markdown) of a page. AArgument is what the page is
    /// about: a path, a topic id, the name of a resource or the message of an
    /// exception.</summary>
    procedure GetPage(APage: TCWSHelpPage; const AArgument: string; out ATitle, AText: string);
    /// <summary>hlgEnglish or hlgPolish.</summary>
    property ActiveLanguage: TCWSHelpLanguage read FActiveLanguage;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  published
    /// <summary>Language of all texts that are not set. Own texts stay when it
    /// changes.</summary>
    property Language: TCWSHelpLanguage read FLanguage write SetLanguage default hlgEnglish;
    /// <summary>Caption of the help window when neither the manager nor the project has
    /// one.</summary>
    property WindowCaption: string index Ord(tidWindowCaption)
      read GetText write SetText stored IsOwn;
    /// <summary>The two tabs of the left panel.</summary>
    property Contents: string index Ord(tidContents) read GetText write SetText stored IsOwn;
    property Search: string index Ord(tidSearch) read GetText write SetText stored IsOwn;
    /// <summary>Prompts of the two edits.</summary>
    property FindInTopic: string index Ord(tidFindInTopic) read GetText write SetText stored IsOwn;
    property SearchAllTopics: string index Ord(tidSearchAllTopics)
      read GetText write SetText stored IsOwn;
    /// <summary>Toolbar buttons: the caption, or the hint of a button with an icon.</summary>
    property Back: string index Ord(tidBack) read GetText write SetText stored IsOwn;
    property Forward: string index Ord(tidForward) read GetText write SetText stored IsOwn;
    property Home: string index Ord(tidHome) read GetText write SetText stored IsOwn;
    /// <summary>Hints of the previous / next topic buttons.</summary>
    property PreviousTopic: string index Ord(tidPreviousTopic)
      read GetText write SetText stored IsOwn;
    property NextTopic: string index Ord(tidNextTopic) read GetText write SetText stored IsOwn;
    /// <summary>Short captions of these buttons beside their arrows (native look of FMX).</summary>
    property PreviousButton: string index Ord(tidPreviousButton)
      read GetText write SetText stored IsOwn;
    property NextButton: string index Ord(tidNextButton) read GetText write SetText stored IsOwn;
    /// <summary>Hints of the find buttons (VCL).</summary>
    property FindNext: string index Ord(tidFindNext) read GetText write SetText stored IsOwn;
    property FindPrevious: string index Ord(tidFindPrevious)
      read GetText write SetText stored IsOwn;
    /// <summary>Find in the topic without a match.</summary>
    property NoMatches: string index Ord(tidNoMatches) read GetText write SetText stored IsOwn;
    /// <summary>Search in all topics without a result.</summary>
    property NoResults: string index Ord(tidNoResults) read GetText write SetText stored IsOwn;
    /// <summary>Number of results: the forms separated by '|', %d is the number. One form
    /// for all numbers, two for "1" and "all others" ('%d result|%d results'), three for
    /// "1", "2 to 4, 22 to 24, ..." and "all others" as in Polish.</summary>
    property ResultCount: string index Ord(tidResultCount) read GetText write SetText stored IsOwn;
    /// <summary>Context menu of the two edits.</summary>
    property Undo: string index Ord(tidUndo) read GetText write SetText stored IsOwn;
    property Cut: string index Ord(tidCut) read GetText write SetText stored IsOwn;
    property Copy: string index Ord(tidCopy) read GetText write SetText stored IsOwn;
    property Paste: string index Ord(tidPaste) read GetText write SetText stored IsOwn;
    property Delete: string index Ord(tidDelete) read GetText write SetText stored IsOwn;
    property SelectAll: string index Ord(tidSelectAll) read GetText write SetText stored IsOwn;
    /// <summary>Page: the path %s does not exist.</summary>
    property NotFoundTitle: string index Ord(tidNotFoundTitle)
      read GetText write SetText stored IsOwn;
    property NotFoundText: string index Ord(tidNotFoundText)
      read GetText write SetText stored IsOwn;
    /// <summary>Page: the content cannot be read. Its text is the message of the
    /// exception.</summary>
    property LoadErrorTitle: string index Ord(tidLoadErrorTitle)
      read GetText write SetText stored IsOwn;
    /// <summary>Page: the content has no topics.</summary>
    property NoTopicsTitle: string index Ord(tidNoTopicsTitle)
      read GetText write SetText stored IsOwn;
    property NoTopicsText: string index Ord(tidNoTopicsText)
      read GetText write SetText stored IsOwn;
    /// <summary>Page: the topic %s does not exist (TopicNotFoundText) or has no content
    /// (TopicEmptyText).</summary>
    property TopicNotFoundTitle: string index Ord(tidTopicNotFoundTitle)
      read GetText write SetText stored IsOwn;
    property TopicNotFoundText: string index Ord(tidTopicNotFoundText)
      read GetText write SetText stored IsOwn;
    property TopicEmptyText: string index Ord(tidTopicEmptyText)
      read GetText write SetText stored IsOwn;
    /// <summary>Page: a topic is asked for and nothing is loaded.</summary>
    property NoContentTitle: string index Ord(tidNoContentTitle)
      read GetText write SetText stored IsOwn;
    property NoContentText: string index Ord(tidNoContentText)
      read GetText write SetText stored IsOwn;
    /// <summary>Page of the designer for content in the resource %s.</summary>
    property ResourceTitle: string index Ord(tidResourceTitle)
      read GetText write SetText stored IsOwn;
    property ResourceText: string index Ord(tidResourceText)
      read GetText write SetText stored IsOwn;
  end;

/// <summary>hlgPolish or hlgEnglish, from the language of the user interface of the
/// system.</summary>
function CWSHelpSystemLanguage: TCWSHelpLanguage;
/// <summary>The page for a project without any topic to open: hpgNotFound with the path
/// in AArgument when its folder does not exist, else hpgNoTopics.</summary>
function CWSHelpEmptyPage(AProject: TCWSHelpProject; out AArgument: string): TCWSHelpPage;

implementation

uses
  {$IFDEF MSWINDOWS}
  Winapi.Windows,
  {$ENDIF}
  System.SysUtils, System.IOUtils, System.Math,
  CWS.Help.Core.Content;

const
  // the same order as TTextId
  TextTable: array[TCWSHelpTexts.TTextId, hlgEnglish..hlgPolish] of string = (
    ('Help', 'Pomoc'),
    ('Contents', 'Spis tre'#$015B'ci'),
    ('Search', 'Szukaj'),
    ('Find in topic', 'Znajd'#$017A' w temacie'),
    ('Search all topics', 'Szukaj w ca'#$0142'ej pomocy'),
    ('Back', 'Wstecz'),
    ('Forward', 'Dalej'),
    ('Home', 'Strona g'#$0142#$00F3'wna'),
    ('Previous topic', 'Poprzedni temat'),
    ('Next topic', 'Nast'#$0119'pny temat'),
    ('Prev', 'Poprz.'),
    ('Next', 'Nast.'),
    ('Find next', 'Znajd'#$017A' nast'#$0119'pne'),
    ('Find previous', 'Znajd'#$017A' poprzednie'),
    ('No matches', 'Nie znaleziono'),
    ('No results', 'Brak wynik'#$00F3'w'),
    ('%d result|%d results', '%d wynik|%d wyniki|%d wynik'#$00F3'w'),
    ('Undo', 'Cofnij'),
    ('Cut', 'Wytnij'),
    ('Copy', 'Kopiuj'),
    ('Paste', 'Wklej'),
    ('Delete', 'Usu'#$0144),
    ('Select all', 'Zaznacz wszystko'),
    ('Help content not found', 'Nie znaleziono tre'#$015B'ci pomocy'),
    ('The path `%s` does not exist.', #$015A'cie'#$017C'ka `%s` nie istnieje.'),
    ('Help content cannot be loaded', 'Nie mo'#$017C'na wczyta'#$0107' tre'#$015B'ci pomocy'),
    ('No help topics', 'Brak temat'#$00F3'w pomocy'),
    ('The content has neither a `help.json` with topics nor `*.md` files.',
     'Nie ma tu ani pliku `help.json` z tematami, ani plik'#$00F3'w `*.md`.'),
    ('Topic not found', 'Nie znaleziono tematu'),
    ('The topic `%s` does not exist.', 'Temat `%s` nie istnieje.'),
    ('The topic `%s` has no readable content.',
     'Nie mo'#$017C'na odczyta'#$0107' tre'#$015B'ci tematu `%s`.'),
    ('No help content', 'Brak tre'#$015B'ci pomocy'),
    ('No help project is loaded.', 'Nie wczytano '#$017C'adnego projektu pomocy.'),
    ('Help from a resource', 'Pomoc z zasobu'),
    ('The content is in the resource `%s`, which is linked into the application. ' +
     'It is shown at run time only.',
     'Tre'#$015B#$0107' jest w zasobie `%s`, do'#$0142#$0105'czonym do aplikacji. ' +
     'Wida'#$0107' j'#$0105' dopiero w dzia'#$0142'aj'#$0105'cym programie.'));

  // the arrow keys left and right
  KeyNames: array[hlgEnglish..hlgPolish, Boolean] of string = (
    ('Left', 'Right'),
    ('Strza'#$0142'ka w lewo', 'Strza'#$0142'ka w prawo'));

function CWSHelpSystemLanguage: TCWSHelpLanguage;
var
  LPolish: Boolean;
begin
  {$IFDEF MSWINDOWS}
  LPolish := GetUserDefaultUILanguage and $3FF = LANG_POLISH;
  {$ELSE}
  // names like "pl-PL,pl" or "pl_PL,pl", the preferred one first; the parameter is not used
  LPolish := (System.GetUILanguages(0) + ',').Split([',', '-', '_'])[0].ToLower = 'pl';
  {$ENDIF}
  if LPolish then
    Result := hlgPolish
  else
    Result := hlgEnglish;
end;

function CWSHelpEmptyPage(AProject: TCWSHelpProject; out AArgument: string): TCWSHelpPage;
var
  LFolder: string;
begin
  Result := hpgNoTopics;
  AArgument := '';
  if not (AProject.Source is TCWSHelpFolderSource) then
    Exit;
  // a .zip file that does not exist is taken for a folder too
  LFolder := TCWSHelpFolderSource(AProject.Source).BaseDir;
  if not TDirectory.Exists(LFolder) and not TFile.Exists(LFolder) then
  begin
    Result := hpgNotFound;
    AArgument := LFolder;
  end;
end;

{ TCWSHelpTexts }

constructor TCWSHelpTexts.Create(AOwner: TPersistent);
begin
  inherited Create;
  FOwner := AOwner;
end;

function TCWSHelpTexts.GetOwner: TPersistent;
begin
  Result := FOwner;
end;

procedure TCWSHelpTexts.Assign(ASource: TPersistent);
var
  LId: TTextId;
begin
  if not (ASource is TCWSHelpTexts) then
  begin
    inherited Assign(ASource);
    Exit;
  end;
  BeginUpdate;
  try
    Language := TCWSHelpTexts(ASource).Language;
    for LId := Low(TTextId) to High(TTextId) do
      SetText(Ord(LId), TCWSHelpTexts(ASource).FOwn[LId]);
  finally
    EndUpdate;
  end;
end;

procedure TCWSHelpTexts.BeginUpdate;
begin
  Inc(FUpdateCount);
end;

procedure TCWSHelpTexts.EndUpdate;
begin
  Dec(FUpdateCount);
  if (FUpdateCount = 0) and FChanged then
    Changed;
end;

procedure TCWSHelpTexts.Changed;
begin
  FChanged := FUpdateCount > 0;
  if not FChanged and Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TCWSHelpTexts.SetLanguage(AValue: TCWSHelpLanguage);
begin
  if FLanguage <> AValue then
  begin
    FLanguage := AValue;
    FActiveLanguage := AValue;
    if AValue = hlgSystem then
      FActiveLanguage := CWSHelpSystemLanguage;
    Changed;
  end;
end;

function TCWSHelpTexts.GetText(AIndex: Integer): string;
begin
  Result := FOwn[TTextId(AIndex)];
  if Result = '' then
    Result := TextTable[TTextId(AIndex), FActiveLanguage];
end;

procedure TCWSHelpTexts.SetText(AIndex: Integer; const AValue: string);
begin
  if FOwn[TTextId(AIndex)] <> AValue then
  begin
    FOwn[TTextId(AIndex)] := AValue;
    Changed;
  end;
end;

function TCWSHelpTexts.IsOwn(AIndex: Integer): Boolean;
begin
  Result := FOwn[TTextId(AIndex)] <> '';
end;

function TCWSHelpTexts.BackHint: string;
begin
  Result := Back + ' (Alt+' + KeyNames[FActiveLanguage, False] + ')';
end;

function TCWSHelpTexts.ForwardHint: string;
begin
  Result := Forward + ' (Alt+' + KeyNames[FActiveLanguage, True] + ')';
end;

function TCWSHelpTexts.EditCommandText(ACommand: TCWSHelpEditCommand): string;
begin
  Result := GetText(Ord(tidUndo) + Ord(ACommand)); // the same order
end;

function TCWSHelpTexts.ResultCountText(ACount: Integer): string;
var
  LForms: TArray<string>;
  LForm: Integer;
begin
  LForms := ResultCount.Split(['|']);
  if ACount = 1 then
    LForm := 0
  else if (Length(LForms) > 2) and not (InRange(ACount mod 10, 2, 4) and
    not InRange(ACount mod 100, 12, 14)) then
    LForm := 2
  else
    LForm := 1;
  // no Format: a wrong own text must not raise an exception
  Result := LForms[Min(LForm, High(LForms))].Replace('%d', IntToStr(ACount));
end;

procedure TCWSHelpTexts.GetPage(APage: TCWSHelpPage; const AArgument: string;
  out ATitle, AText: string);
begin
  ATitle := '';
  AText := '';
  case APage of
    hpgNotFound:
      begin
        ATitle := NotFoundTitle;
        AText := NotFoundText;
      end;
    hpgLoadError:
      begin
        ATitle := LoadErrorTitle;
        AText := '%s';
      end;
    hpgNoTopics:
      begin
        ATitle := NoTopicsTitle;
        AText := NoTopicsText;
      end;
    hpgTopicNotFound:
      begin
        ATitle := TopicNotFoundTitle;
        AText := TopicNotFoundText;
      end;
    hpgTopicEmpty:
      begin
        ATitle := TopicNotFoundTitle;
        AText := TopicEmptyText;
      end;
    hpgNoContent:
      begin
        ATitle := NoContentTitle;
        AText := NoContentText;
      end;
    hpgResource:
      begin
        ATitle := ResourceTitle;
        AText := ResourceText;
      end;
  end;
  AText := AText.Replace('%s', AArgument);
end;

end.
