# Tematy i drzewo spisu treści {#top}

Drzewo po lewej stronie to spis treści pomocy. Czytelnik zobaczy tematy w tej samej kolejności i zagnieżdżeniu.

## Dodawanie {#add}

| Polecenie | Gdzie trafia nowa pozycja |
|---|---|
| **New topic...** (nowy temat, `Ctrl+T`) | Za wybranym tematem, na tym samym poziomie |
| **New subtopic...** (nowy podtemat) | Do wnętrza wybranego tematu, jako ostatni |
| **New group...** (nowa grupa) | Za wybranym tematem, na tym samym poziomie, bez tekstu |

Edytor pyta o tytuł i tworzy z niego identyfikator oraz nazwę pliku: małe litery, bez polskich znaków, z łącznikami zamiast spacji. Z tytułu *Instalacja na serwerze* powstaje identyfikator `instalacja-na-serwerze` i plik `instalacja-na-serwerze.md`. Jeżeli identyfikator jest zajęty, edytor dodaje numer. Jedno i drugie można zmienić we [właściwościach](topic:editor-properties).

Plik powstaje przy najbliższym zapisie.

## Grupy {#groups}

Grupa ma tytuł, ale nie ma strony. W oknie pomocy kliknięcie grupy rozwija ją lub zwija. Link do grupy otwiera pierwszy temat w jej wnętrzu, który ma tekst. Grupa staje się tematem, gdy w jej właściwościach zostanie wpisana nazwa pliku.

## Przenoszenie {#move}

Temat można przeciągnąć myszą w inne miejsce:

- górna krawędź wiersza oznacza miejsce przed tym tematem,
- dolna krawędź oznacza miejsce za nim,
- środek wiersza oznacza wnętrze tematu, na końcu jego podtematów,
- puste miejsce pod drzewem oznacza koniec spisu.

`Esc` przerywa przenoszenie. Temat przenosi się razem z podtematami i nie można go włożyć do żadnego z nich.

To samo można zrobić poleceniami z menu **Topic** albo klawiszami w drzewie:

| Polecenie | Klawisze w drzewie | Skutek |
|---|---|---|
| **Move up**, **Move down** (w górę, w dół) | `Ctrl+Up`, `Ctrl+Down` | Zmienia kolejność na tym samym poziomie |
| **Move one level out** (poziom wyżej) | `Ctrl+Left` | Umieszcza temat za jego tematem nadrzędnym |
| **Move one level in** (poziom niżej) | `Ctrl+Right` | Czyni go ostatnim podtematem poprzedniego tematu |

Przenoszenie w drzewie zmienia tylko spis treści. Plik pozostaje w swoim folderze, a linki działają dalej.

## Usuwanie {#remove}

**Topic > Remove...** (usuń, w drzewie klawisz `Delete`) po potwierdzeniu usuwa ze spisu treści temat i jego podtematy.

> [!IMPORTANT] Ważne
> Pliki pozostają na dysku, a [sprawdzanie](topic:editor-check) zgłasza je potem jako nieużywane. Nowy temat, który nie był jeszcze zapisany, nie ma pliku i jego tekst przepada. Zmian w drzewie nie można cofnąć.

Po usunięciu tematu startowego staje się nim pierwszy temat, który ma tekst.

## Klawiatura w drzewie {#keys}

Strzałki oraz `Home`, `End`, `PgUp` i `PgDn` zmieniają wybrany temat. `Left` zwija gałąź albo przechodzi do tematu nadrzędnego, `Right` rozwija ją albo przechodzi do pierwszego podtematu. Litera przenosi do następnego tytułu, który się od niej zaczyna. `Insert` dodaje temat, `Delete` usuwa. Prawy przycisk myszy i klawisz menu otwierają menu z poleceniami dla tematu.
