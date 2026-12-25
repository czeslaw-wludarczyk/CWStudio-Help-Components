# TCWSHelpContainer {#top}

Kontener to cała pomoc w jednej kontrolce: pasek narzędzi z historią i ścieżką, drzewo spisu treści, szukanie we wszystkich tematach i [przeglądarka tekstu](topic:viewer). Zawiera go też okno pomocy, które otwiera [manager](topic:manager).

## Treść {#content}

| Właściwość | Treść |
|---|---|
| `Project` | `TCWSHelpProject` utworzony w kodzie, zob. [Jeden projekt dla kilku komponentów](topic:manager#project) |
| `ResourceName` | Plik zip dołączony do exe jako zasób |
| `ContentPath` | Folder lub plik zip |

Jeżeli ustawionych jest kilka, używana jest pierwsza w tej kolejności. Gdy treści brakuje, jest uszkodzona albo nie ma w niej tematów, na kontrolce pojawia się komunikat, a nie wyjątek. `Reload` wczytuje treść ponownie.

## Nawigacja w kodzie {#navigation}

| Metoda | Działanie |
|---|---|
| `GoTopic('install')`, `GoTopic('install', 'steps')` | Otwiera temat, w drugiej postaci na wskazanym nagłówku |
| `GoHome`, `GoBack`, `GoForward` | Temat startowy i historia |
| `GoPreviousTopic`, `GoNextTopic` | W kolejności spisu treści |
| `GoContext(200)`, `GoKeyword('setup')` | Według numeru lub słowa kluczowego |
| `ShowSearchTab('text')`, `ShowContentsTab` | Dwie karty po lewej stronie |

Metody `Go` zwracają `False`, gdy celu nie ma. `CurrentTopic` to identyfikator pokazywanego tematu, a `OnTopicChange` informuje o zmianie.

## Części {#parts}

`ShowToolbar` i `ShowOutline` pokazują lub ukrywają pasek narzędzi i lewy panel, a `OutlineWidth` to szerokość panelu. Właściwości przeglądarki tekstu są pod `Viewer`, na przykład `Viewer.Zoom`.

## Opcje drzewa spisu treści {#tree-options}

`TreeOptions` jest takie samo w kontenerze i w managerze, w VCL i w FMX.

| Właściwość | Domyślnie | Znaczenie |
|---|---|---|
| `ShowHeadings` | `True` | Pokazuje pod bieżącym tematem jego nagłówki |
| `HeadingMinLevel`, `HeadingMaxLevel` | 2, 3 | Które poziomy nagłówków są pokazywane |
| `ExpandOnLoad` | `True` | Po wczytaniu rozwija całe drzewo |
| `ExpandCurrent` | `True` | Rozwija pozycję bieżącego tematu |
| `ShowExpandButtons` | `True` | Bez przycisków całe drzewo jest zawsze rozwinięte |
| `ExpandGroupOnClick` | `True` | Kliknięcie grupy rozwija ją lub zwija |
| `SyncSelection` | `True` | Zaznaczenie podąża za linkami, historią i szukaniem |
| `HotTrack` | `True` | Podświetlenie pod myszą, tylko z [wyglądem Fluent lub WinUI](topic:looks) |
| `ShowHints` | `True` | Dymek z całym tytułem, gdy jest on ucięty |
| `Indent`, `RowHeight` | 0 | Rozmiary w pikselach przy skali 100%, 0 oznacza rozmiar właściwy dla wyglądu |

```pascal
HelpContainer.TreeOptions.BeginUpdate;
try
  HelpContainer.TreeOptions.HeadingMaxLevel := 2;
  HelpContainer.TreeOptions.ExpandOnLoad := False;
finally
  HelpContainer.TreeOptions.EndUpdate;
end;
```

## Język i teksty {#texts}

Karty, przyciski, podpowiedzi i komunikaty są po angielsku albo po polsku. Język ustala `Texts`. Działa tak samo w kontenerze i w managerze, w VCL i w FMX, i można go zmienić w każdej chwili.

| `Texts.Language` | Język |
|---|---|
| `hlgEnglish` | Angielski, domyślny |
| `hlgPolish` | Polski |
| `hlgSystem` | Polski w polskim systemie, angielski w każdym innym |

```pascal
// uses CWS.Help.Core.Texts
HelpManager.Texts.Language := hlgPolish;
HelpContainer.Texts.Language := hlgSystem;
```

Pod `Texts` jest też osobna właściwość dla każdego tekstu. Własny tekst zastępuje tekst danego języka, a pusty go przywraca:

```pascal
HelpContainer.Texts.Contents := 'Tematy';
HelpContainer.Texts.SearchAllTopics := 'Szukaj w podręczniku';
```

Dla innego języka trzeba ustawić wszystkie teksty. W tekście komunikatu `%s` oznacza ścieżkę lub temat. W `ResultCount` `%d` to liczba, a pionowa kreska oddziela kolejne formy. W języku polskim są trzy: `'%d wynik|%d wyniki|%d wyników'`.

Do tekstów należą też polecenia menu kontekstowego obu pól edycyjnych: `Undo`, `Cut`, `Copy`, `Paste`, `Delete` i `SelectAll`.

## Kolory w FMX {#chrome}

W VCL pasek narzędzi i drzewo to zwykłe kontrolki Windows. W FMX kontener rysuje je sam, a ich kolory ustala `ChromeTheme`: `cctAuto` dopasowuje się do arkusza stylów przeglądarki tekstu, `cctLight` i `cctDark` są stałe, a `cctCustom` używa kolorów przypisanych do `ChromePalette`.

```pascal
// FMX
HelpContainer.Viewer.StyleSheet.LoadPreset(hspDark);
HelpContainer.ChromeTheme := cctAuto;
```

## Zdarzenia {#events}

`OnLinkClick`, `OnAppLink` i `OnResolveImage` działają jak w [TCWSHelpViewer](topic:viewer#events). `OnTopicLink` ma jeden parametr więcej, `AHandled`: przy wartości `True` kontener nie otwiera tematu.
