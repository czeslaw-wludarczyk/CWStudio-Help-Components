# Komponenty {#top}

CWSHelp pokazuje projekty pomocy w aplikacjach Delphi 13. VCL i FMX mają komponenty o tych samych nazwach i prawie tych samych właściwościach, ale w różnych modułach.

## Który komponent do czego {#which}

| Zadanie | Komponent |
|---|---|
| Otwierać pomoc w osobnym oknie, klawiszem F1 lub z menu | [TCWSHelpManager](topic:manager) |
| Pokazać całą pomoc wewnątrz formularza, ze spisem treści i szukaniem | [TCWSHelpContainer](topic:container) |
| Pokazać pojedynczy tekst w Markdownie, na przykład listę zmian | [TCWSHelpViewer](topic:viewer) |

Są na stronie palety **CWS Help**. Na jednym formularzu można użyć kilku z nich.

## Moduły {#units}

| Komponent | VCL | FMX |
|---|---|---|
| `TCWSHelpManager`, `TCWSHelpForm` | `CWS.Help.Vcl.HelpForm` | `CWS.Help.Fmx.HelpForm` |
| `TCWSHelpContainer` | `CWS.Help.Vcl.Container` | `CWS.Help.Fmx.Container` |
| `TCWSHelpViewer` | `CWS.Help.Vcl.Viewer` | `CWS.Help.Fmx.Viewer` |

Typy zdarzeń są w `CWS.Help.Core.Viewer` i `CWS.Help.Core.Document`, gotowe zestawy stylów `hspLight` i `hspDark` w `CWS.Help.Core.Style`, a języki `hlgEnglish`, `hlgPolish` i `hlgSystem` w `CWS.Help.Core.Texts`. W jednym module nie należy używać naraz modułów VCL i FMX, bo nazwy klas są takie same.

## Instalacja {#install}

1. Zamknąć RAD Studio.
2. Uruchomić `Install.bat` w folderze biblioteki.
3. Uruchomić RAD Studio. Komponenty są na palecie, a edytor pomocy w menu **Tools > CWS Help Editor**.

Instalator buduje pakiety dla Win32 i Win64, rejestruje je w IDE i dodaje ścieżki biblioteki. `Install.bat -Uninstall` usuwa te wpisy, a zbudowane pliki pozostawia.

Po przeniesieniu biblioteki do innego folderu trzeba ponownie uruchomić `Install.bat`.

## Pakiety {#packages}

| Pakiet | Zawartość |
|---|---|
| `CWSHelpCore` | Część wspólna, bez VCL i FMX: Markdown, projekty, szukanie |
| `CWSHelpVcl`, `CWSHelpFmx` | Komponenty |
| `dclCWSHelpVcl`, `dclCWSHelpFmx` | Pakiety projektowe dla IDE |
| `CWSHelpVclFluent` | Wygląd Fluent dla VCL, wymaga CWStudio Components Library |
| `CWSHelpFmxWinUI` | Wygląd WinUI 3 dla FMX, wymaga CWStudio FMX Components Library |

Dwa ostatnie są opcjonalne, zob. [Wygląd](topic:looks). Instalator pomija je, gdy potrzebna biblioteka nie jest zainstalowana. Biblioteki FMX wymaga też zbudowanie edytora pomocy.

## W edytorze formularzy {#designer}

`TCWSHelpViewer` i `TCWSHelpContainer` pokazują na formularzu prawdziwą treść. Po zmianie plików trzeba wybrać z menu kontekstowego komponentu **Reload help** (wczytaj pomoc ponownie). `TCWSHelpManager` nic w edytorze formularzy nie robi, także przy `Active = True`.

> [!NOTE] Uwaga
> Przycisk z trzema kropkami zapisuje pełną ścieżkę, której nie ma na innych komputerach. Lepiej ustawić ścieżkę w `OnCreate` formularza, jak w szybkim starcie, albo użyć [zasobu w exe](topic:packaging#resource).
