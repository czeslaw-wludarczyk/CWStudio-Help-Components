# Różnice między VCL i FMX {#top}

Klasy mają te same nazwy i większość kodu można skopiować. Różnice są w tych miejscach.

| Zagadnienie | VCL | FMX |
|---|---|---|
| Moduły | `CWS.Help.Vcl.*` | `CWS.Help.Fmx.*` |
| Wyrównanie w kodzie | `alClient` | `TAlignLayout.Client` |
| Kto obsługuje F1 | Sam VCL | Manager, można to wyłączyć właściwością `HandleF1` |
| `HelpContext` formularza | Jest | Nie ma, tylko kontrolki ze stylem |
| F1 bez numeru | Nic się nie dzieje | Otwiera się pomoc |
| F1 z nieznanym numerem | Komunikat VCL | Szukanie przechodzi do obiektu nadrzędnego |
| Parametr `ShowHelpFor` | `TControl` | `TFmxObject` |
| Rysowanie | Direct2D lub GDI, `RenderMode` | Kanwa FMX |
| Kolory stylu aplikacji | `FollowVclStyle` | Niedostępne |
| Pasek narzędzi i drzewo kontenera | Kontrolki Windows | Rysowane, `ChromeTheme` i `ChromePalette` |
| Dodatkowy wygląd | Fluent | WinUI 3 |
| Tylko tutaj | `BorderStyle`, `IsUsingGdi` | `GetHeadings`, `OnStyleSheetChanged`, `HookForm`, `UnhookForm` |
| Platformy | Windows | Windows. Moduły kompilują się też dla macOS, ale nie były tam testowane |

## Treść pomocy {#content}

Projekt pomocy jest dla obu taki sam. Jeden folder lub jeden plik zip może służyć aplikacji VCL i aplikacji FMX. Do obrazów najlepiej używać PNG lub JPG.

## Przenoszenie kodu z VCL do FMX {#porting}

1. Zmienić moduły w `uses`.
2. Zmienić `alClient` na `TAlignLayout.Client`.
3. Usunąć `HelpContext` formularzy i ustawić tę właściwość na kontrolce, która zawiera pozostałe, na przykład na `TPanel`.
4. Usunąć `FollowVclStyle`, `RenderMode` i `BorderStyle`.

Więcej o obu sposobach działania F1 jest w temacie [F1 i pomoc kontekstowa](topic:f1).
