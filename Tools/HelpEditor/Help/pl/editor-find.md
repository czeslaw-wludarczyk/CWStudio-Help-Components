# Szukanie i zamiana {#top}

![Pasek szukania ze znalezionym miejscem](img/editor-find.png)

**Edit > Find...** (znajdź, `Ctrl+F`) otwiera pasek szukania, a **Edit > Replace...** (zamień, `Ctrl+H`) otwiera go z drugim wierszem na nowy tekst. Zaznaczony tekst, o ile mieści się w jednym wierszu, staje się szukanym tekstem. `Esc` zamyka pasek.

Szukanie obejmuje źródło w Markdownie, więc znajduje także adresy linków i nazwy obrazów. Szukany jest zwykły tekst, wzorców nie ma.

## W jednym temacie {#topic}

Przy ustawieniu **This topic** (ten temat) szukanie działa już podczas pisania. Obok pola widać numer bieżącego trafienia i ich liczbę, na przykład `3 / 12`.

- `Enter` lub `F3` przechodzi do następnego trafienia, `Shift+Enter` lub `Shift+F3` do poprzedniego. Po ostatnim szukanie zaczyna się od początku tekstu.
- **Match case** rozróżnia wielkie i małe litery.
- **Whole word** pomija trafienia wewnątrz dłuższych słów.

## We wszystkich tematach {#all}

1. Na pasku szukania wybrać z listy **All topics** (wszystkie tematy).
2. Nacisnąć `Enter`. W panelu pod tekstem pojawią się trafienia: temat, wiersz i tekst.
3. Kliknąć wiersz dwukrotnie albo nacisnąć na nim `Enter`, aby otworzyć to miejsce.

`F3` przechodzi dalej do następnego tematu z trafieniem. Panel pokazuje najwyżej 1000 wierszy. **View > Search results** pokazuje go i ukrywa.

## Zamiana {#replace}

**Replace** (zamień) zmienia bieżące trafienie i przechodzi do następnego. **Replace all** (zamień wszystkie) zmienia wszystkie trafienia w wybranym zakresie.

We wszystkich tematach **Replace all** najpierw pyta i podaje liczbę trafień oraz tematów, których dotyczy zamiana. Pliki tylko do odczytu i takie, których nie da się odczytać, zostają wymienione i pominięte.

> [!WARNING] Ostrzeżenie
> Zamiana we wszystkich tematach zmienia także adresy linków i kod. Nie można jej cofnąć jednym poleceniem: w każdym temacie trzeba osobno użyć `Ctrl+Z`. Do czasu zapisania projektu na dysku nic się nie zmienia.
