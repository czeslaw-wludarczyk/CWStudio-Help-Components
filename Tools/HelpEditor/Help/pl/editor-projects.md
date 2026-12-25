# Projekty {#top}

Projekt pomocy to folder. Zawiera `help.json` ze spisem treści, po jednym pliku Markdown na temat oraz obrazy. Nie ma osobnego formatu wynikowego: komponenty czytają te same pliki.

## Tworzenie projektu {#new}

1. Wybrać **File > New project...** (nowy projekt, `Ctrl+N`).
2. Wskazać folder, na przykład `Help` w folderze aplikacji.
3. Wpisać tytuł. Pojawi się on na pasku tytułu okna pomocy.

Edytor od razu zapisuje `help.json` i `index.md` z pierwszym tematem. Jeżeli w folderze jest już plik `index.md`, zostaje zachowany i użyty. Folder, w którym istnieje już projekt, jest odrzucany: taki projekt trzeba otworzyć.

## Otwieranie projektu {#open}

**File > Open folder...** (otwórz folder, `Ctrl+O`) otwiera dowolny folder z plikami Markdown. **File > Open recent** (ostatnio otwierane) pokazuje 8 ostatnich folderów.

- Gdy nie ma `help.json`, edytor tworzy płaską listę z plików `.md` w folderze. Pierwszy zapis utworzy `help.json`.
- Plik projektu o nazwie `toc.json` jest używany i zachowuje swoją nazwę.
- Archiwum zip nie można edytować. Trzeba je najpierw rozpakować i otworzyć folder.

## Zapisywanie {#save}

**File > Save** (zapisz, `Ctrl+S`) zapisuje zmienione teksty, a po nich plik projektu. Wcześniej nic nie trafia na dysk, z dwoma wyjątkami: są to nowy projekt i [obrazy skopiowane do folderu pomocy](topic:editor-links#images).

- Nowe pliki mają kodowanie UTF-8 i końce wierszy Windows. Istniejące zachowują swoje kodowanie i końce wierszy.
- Plik ANSI zmienia się w UTF-8, gdy w tekście są znaki, których nie da się zapisać w ANSI.
- Plik, którego nie da się odtworzyć bez strat, jest otwierany tylko do odczytu. Informuje o tym pasek stanu.
- Właściwości w `help.json`, których edytor nie zna, pozostają bez zmian.

Przed zamknięciem projektu edytor pyta, czy zapisać zmiany.

## Gdy plik zmieni inny program {#conflicts}

Gdy okno edytora staje się aktywne, edytor wczytuje ponownie pliki zmienione poza nim, o ile nie mają w edytorze niezapisanych zmian. Kroki cofania takiego tekstu przepadają.

Jeżeli plik zmienił się w obu miejscach, przy zapisie edytor pyta o każdy z nich:

| Odpowiedź | Skutek |
|---|---|
| **Overwrite** (zastąp) | Tekst z edytora zastępuje plik |
| **Skip** (pomiń) | Plik pozostaje bez zmian, a zmiana pozostaje w edytorze jako niezapisana |
| **Cancel** (anuluj) | Nic nie zostaje zapisane |

Wszystkie pytania padają przed zapisaniem pierwszego pliku.

## Tytuł projektu {#title}

**File > Project title...** zmienia tytuł. Tytuł projektu nie zależy od tytułu tematu startowego.

## Eksport do zip {#export}

**File > Export as zip...** pakuje projekt do jednego pliku dla właściwości `ContentPath` albo jako zasób w exe, zob. [Dołączanie pomocy do aplikacji](topic:packaging).

- Niezapisane zmiany trzeba najpierw zapisać, edytor o to pyta.
- Archiwum musi leżeć poza folderem pomocy. Edytor proponuje folder nadrzędny.
- Pomijane są pliki i foldery o nazwach zaczynających się od kropki, `__history`, `__recovery`, `*.bak` i `*.tmp`.

> [!TIP] Wskazówka
> Przed eksportem warto uruchomić [sprawdzanie](topic:editor-check). Sam eksport nie szuka błędów.
