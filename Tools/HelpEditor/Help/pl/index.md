# Pomoc edytora CWSHelp {#top}

CWSHelp pokazuje w aplikacjach Delphi, VCL i FMX, pomoc napisaną w Markdownie. Składa się z dwóch części i ta pomoc opisuje obie:

- **edytor pomocy**, czyli program, w którym pisze się i porządkuje tematy pomocy,
- **komponenty**, które pokazują pomoc w aplikacji i otwierają ją klawiszem F1.

Ta pomoc sama jest zwykłym projektem pomocy: można ją otworzyć i zmieniać w edytorze, a wyświetlają ją komponenty FMX.

![Główne okno edytora pomocy](img/editor-window.png)

## Od czego zacząć {#start}

| Zadanie | Temat |
|---|---|
| Utworzyć lub otworzyć projekt pomocy | [Projekty](topic:editor-projects) |
| Dodać, przenieść lub usunąć temat | [Tematy i drzewo spisu treści](topic:editor-topics) |
| Sprawdzić, jak coś zapisać w Markdownie | [Tekst, nagłówki i listy](topic:markdown-basics) |
| Znaleźć niedziałające linki przed wydaniem | [Sprawdzanie projektu](topic:editor-check) |
| Pokazać pomoc w aplikacji VCL | [Szybki start: VCL](topic:quickstart-vcl) |
| Pokazać pomoc w aplikacji FMX | [Szybki start: FMX](topic:quickstart-fmx) |
| Umieścić pomoc w pliku exe | [Dołączanie pomocy do aplikacji](topic:packaging) |

## Od pustego folderu do F1 {#path}

1. W edytorze wybrać **File > New project...** i wskazać pusty folder.
2. Dodać tematy poleceniem **Topic > New topic...** i napisać teksty.
3. Tematom, które ma otwierać F1, nadać numer w polu **Contexts**, na przykład `200`.
4. Zapisać projekt klawiszami `Ctrl+S` i sprawdzić go klawiszem `F7`.
5. W aplikacji położyć na głównym formularzu `TCWSHelpManager` i nadać właściwości `HelpContext` kontrolki ten sam numer.

Kroki po stronie aplikacji opisują tematy [Szybki start: VCL](topic:quickstart-vcl) i [Szybki start: FMX](topic:quickstart-fmx).

## Pojęcia {#terms}

| Pojęcie | Znaczenie |
|---|---|
| Projekt | Folder z plikiem `help.json` i tekstami tematów |
| Temat | Jedna strona pomocy: tytuł, identyfikator i plik Markdown (`.md`) |
| Grupa | Pozycja spisu treści bez własnego tekstu. Służy tylko do zebrania innych tematów |
| Kontekst | Liczba całkowita, która łączy temat z właściwością `HelpContext` kontrolki |
| Kotwica | Nazwa nagłówka. Link może prowadzić prosto do niego |
