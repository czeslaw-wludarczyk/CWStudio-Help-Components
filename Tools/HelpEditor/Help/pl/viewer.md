# TCWSHelpViewer {#top}

`TCWSHelpViewer` pokazuje jeden tekst w Markdownie. Nie ma spisu treści ani szukania we wszystkich tematach. To zadanie komponentu [TCWSHelpContainer](topic:container), który zawiera w sobie taką przeglądarkę.

## Skąd pochodzi tekst {#content}

| Element | Zastosowanie |
|---|---|
| `FileName` | Plik Markdown. Jest wczytywany przy ustawieniu właściwości i przy wczytywaniu formularza |
| `Lines` | Tekst zapisany w formularzu |
| `Markdown` | Ten sam tekst jako jeden łańcuch, tylko w kodzie |
| `LoadFromFile`, `LoadFromStream` | Wczytywanie w kodzie |

Obowiązuje ostatnie przypisanie: nowy tekst w `Lines` czyści `FileName`. `Reload` wczytuje plik ponownie.

Gdy plik podany w `FileName` nie istnieje, nie ma wyjątku: na kontrolce pojawia się komunikat. `LoadFromFile` zgłasza wyjątek.

Obrazy są szukane w `BaseDirectory`. Gdy ta właściwość jest pusta, w folderze wczytanego pliku. Samo `BaseDirectory` niczego nie pokazuje.

```pascal
HelpViewer.FileName := ExtractFilePath(ParamStr(0)) + 'changes.md';

HelpViewer.Markdown := '# Hello' + sLineBreak + sLineBreak + 'This is **Markdown**.';
```

Ten kod jest taki sam w VCL i w FMX.

## Właściwości {#properties}

| Właściwość | Znaczenie |
|---|---|
| `Zoom` | Powiększenie w procentach, od 25 do 500. Są też `ZoomIn`, `ZoomOut`, `ZoomReset` |
| `StyleSheet` | Czcionki, kolory i odstępy, zob. [Wygląd](topic:looks) |
| `WrapCodeBlocks` | Zawija długie wiersze kodu, domyślnie wyłączone |
| `HighlightCode` | Kolory w blokach kodu, domyślnie włączone |
| `SmoothScrolling` | Płynne przewijanie, domyślnie włączone |

Tylko w VCL:

| Właściwość | Znaczenie |
|---|---|
| `RenderMode` | `hrmAuto`, `hrmDirect2D` lub `hrmGDI` (moduł `CWS.Help.Vcl.Canvas`). Tryb automatyczny to Direct2D, a gdy jest niedostępny, GDI |
| `FollowVclStyle` | Przejmuje kolory aktywnego stylu VCL |
| `BorderStyle` | Obramowanie kontrolki |

Tylko w FMX: `GetHeadings` zwraca nagłówki tekstu, a `OnStyleSheetChanged` informuje o zmianie arkusza stylów.

## Szukanie {#find}

`FindText` zaznacza wszystkie trafienia, przechodzi do pierwszego i zwraca ich liczbę. `FindNext` i `FindPrevious` przechodzą dalej, a `ClearFind` usuwa zaznaczenia.

```pascal
if HelpViewer.FindText('license') = 0 then
  HelpViewer.ClearFind;
```

## Zdarzenia {#events}

| Zdarzenie | Kiedy |
|---|---|
| `OnLinkClick` | Przed każdym linkiem. Po `AHandled := True` komponent nic więcej nie robi |
| `OnTopicLink` | Link `topic:`. Bez kontenera komponent sam nie otwiera tematów |
| `OnAppLink` | Link `app:`, z działaniem i parametrami |
| `OnResolveImage` | Potrzebny jest obraz: można podać nazwę pliku albo strumień. Strumień zwalnia komponent |

Obsługa linku `[Opcje](app:options?page=general)`, taka sama w VCL i w FMX:

```pascal
procedure TMainForm.HelpAppLink(Sender: TObject; const AAction: string; AParams: TStrings);
begin
  if AAction = 'options' then
    ShowOptions(AParams.Values['page']);
end;
```

`ShowOptions` oznacza tu metodę aplikacji. Typy pozostałych zdarzeń są w `CWS.Help.Core.Viewer` i `CWS.Help.Core.Document`.

Linki do stron internetowych otwierają przeglądarkę bez żadnego kodu.
