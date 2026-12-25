# Pisanie tekstu {#top}

Pośrodku okna znajduje się tekst tematu w Markdownie. [Podgląd](topic:editor-preview) po prawej odświeża się chwilę po napisaniu. Co można zapisać i jak, opisuje temat [Tekst, nagłówki i listy](topic:markdown-basics).

## Polecenia formatowania {#commands}

Polecenia są w menu **Insert** i na przyciskach nad tekstem.

| Polecenie | Klawisze | Skutek |
|---|---|---|
| **Heading 1** do **Heading 3** (nagłówki) | `Ctrl+1` do `Ctrl+3` | Zmienia wiersze w nagłówki tego poziomu. Ten sam poziom wybrany ponownie usuwa nagłówek |
| **Bold**, **Italic** (pogrubienie, kursywa) | `Ctrl+B`, `Ctrl+I` | Otacza znacznikami zaznaczenie albo słowo przy kursorze lub usuwa te znaczniki |
| **Code** (kod) | | To samo ze znacznikami kodu. Kilka zaznaczonych wierszy staje się blokiem kodu |
| **Bulleted list**, **Numbered list** (listy) | | Zmienia zaznaczone wiersze w listę albo usuwa znaczniki listy |
| **Table** (tabela) | | Wstawia pustą tabelę o 3 kolumnach poniżej wiersza z kursorem |
| **Link**, **Link to topic...**, **Image...** (linki i obraz) | `Ctrl+K`, `Ctrl+Shift+K` | Zob. [Linki i obrazy w edytorze](topic:editor-links) |

`Tab` wcina zaznaczone wiersze o dwie spacje, a `Shift+Tab` cofa wcięcie. Bez zaznaczenia `Tab` wstawia dwie spacje.

Blok kodu utworzony poleceniem **Code** nie ma podanego języka. Aby włączyć [kolorowanie](topic:markdown-code), trzeba dopisać go za trzema początkowymi znakami, na przykład `pascal`.

**View > Word wrap** włącza i wyłącza zawijanie długich wierszy. Dotyczy to tylko widoku, tekst się nie zmienia.

## Cofanie osobno dla każdego tematu {#undo}

`Ctrl+Z` cofa zmianę, a `Ctrl+Y` ją ponawia. Każdy temat ma własne kroki, więc przejście do innego tematu i z powrotem ich nie kasuje, podobnie jak zapis. Edytor pamięta też zaznaczenie i przewinięcie każdego tematu.

Kroki przepadają po zamknięciu projektu oraz wtedy, gdy plik zmienił inny program i edytor wczytał go ponownie. Temat pamięta najwyżej 1000 kroków.

> [!NOTE] Uwaga
> Cofanie dotyczy tylko tekstu. Zmian w drzewie spisu treści i we właściwościach nie można cofnąć.
