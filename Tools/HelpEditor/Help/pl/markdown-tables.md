# Tabele i ramki {#top}

## Tabele {#tables}

```markdown
| Ustawienie  | Domyślnie | Jednostka |
|:------------|:---------:|----------:|
| Limit czasu | 30        | s         |
| Liczba prób | 3         |           |
```

| Ustawienie  | Domyślnie | Jednostka |
|:------------|:---------:|----------:|
| Limit czasu | 30        | s         |
| Liczba prób | 3         |           |

Drugi wiersz oddziela nagłówek i ustala wyrównanie: `:---` do lewej, `:---:` do środka, `---:` do prawej.

- Każdy wiersz tabeli to jeden wiersz źródła, a pusty wiersz kończy tabelę. Nowy wiersz wewnątrz komórki daje `<br>`.
- Komórki mogą zawierać wyróżnienia, kod, linki i obrazy, ale nie listy ani akapity.
- Kreskę pionową wewnątrz komórki zapisuje się jako `\|`, także w znacznikach kodu.
- Znaczniki nie muszą być równo ustawione, to tylko ułatwia czytanie źródła.

Polecenie **Insert > Table** wstawia pustą tabelę.

## Ramki {#callouts}

Ramka to cytat ze znacznikiem w pierwszym wierszu. Za znacznikiem może stać własny tytuł:

```markdown
> [!NOTE] Uwaga
> Tekst uwagi.

> [!WARNING] Przed aktualizacją
> Trzeba zrobić kopię bazy danych.
```

Jest pięć rodzajów:

> [!NOTE] Uwaga
> `NOTE`: dodatkowa informacja.

> [!TIP] Wskazówka
> `TIP`: lepszy lub szybszy sposób.

> [!IMPORTANT] Ważne
> `IMPORTANT`: coś, o czym czytelnik musi wiedzieć.

> [!WARNING] Ostrzeżenie
> `WARNING`: coś może pójść nie tak.

> [!CAUTION] Niebezpieczeństwo
> `CAUTION`: zagrożenie, na przykład utrata danych.

Bez własnego tytułu ramka ma tytuł po angielsku, na przykład *Note*. W pomocy w innym języku trzeba więc wpisać tytuł za znacznikiem. Jest to zwykły tekst bez formatowania.
