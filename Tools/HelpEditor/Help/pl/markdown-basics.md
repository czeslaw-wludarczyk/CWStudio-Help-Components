# Tekst, nagłówki i listy {#top}

Teksty pisze się w Markdownie: to zwykły tekst z kilkoma znacznikami. Obsługiwana odmiana odpowiada CommonMark i ma dodatkowo tabele oraz ramki znane z GitHuba. Ten temat opisuje podstawy, a następne [linki i obrazy](topic:markdown-links), [tabele i ramki](topic:markdown-tables) oraz [kod](topic:markdown-code).

## Nagłówki {#headings}

```markdown
# Tytuł tematu
## Rozdział {#section}
### Podrozdział
```

Poziomów jest sześć, od `#` do `######`. Każdy temat powinien zaczynać się jednym nagłówkiem poziomu 1. Okno pomocy pokazuje w drzewie spisu treści, pod bieżącym tematem, jego nagłówki poziomów 2 i 3.

Nazwa w `{#...}` to kotwica dla linków, zob. [Kotwice](topic:markdown-links#anchors).

## Akapity {#paragraphs}

Pusty wiersz zaczyna nowy akapit. Pojedynczy koniec wiersza w źródle jest tylko spacją. Aby przejść do nowego wiersza wewnątrz akapitu, trzeba zakończyć wiersz dwiema spacjami lub ukośnikiem odwrotnym albo wpisać `<br>`.

## Wyróżnienia {#emphasis}

| Źródło | Wynik |
|---|---|
| `*kursywa*` lub `_kursywa_` | *kursywa* |
| `**pogrubienie**` | **pogrubienie** |
| `***jedno i drugie***` | ***jedno i drugie*** |
| `~~przekreślenie~~` | ~~przekreślenie~~ |
| `` `kod` `` | `kod` |

## Listy {#lists}

```markdown
- pierwszy
- drugi
  - zagnieżdżony, wcięty o dwie spacje

1. krok pierwszy
2. krok drugi

- [x] gotowe
- [ ] do zrobienia
```

Wynik:

- pierwszy
- drugi
  - zagnieżdżony, wcięty o dwie spacje

1. krok pierwszy
2. krok drugi

- [x] gotowe
- [ ] do zrobienia

Na liście numerowanej zagnieżdżona część musi być wcięta tak daleko, jak tekst elementu nadrzędnego, czyli o trzy spacje po `1. `.

## Cytaty i linie {#quotes}

Znak `>` na początku wierszy tworzy cytat:

> Tekst cytatu.

Trzy łączniki, `---`, w osobnym wierszu między pustymi wierszami rysują poziomą linię. Wpisane bezpośrednio pod tekstem robią z niego nagłówek poziomu 2.

## Znaki specjalne {#escapes}

Ukośnik odwrotny przed znacznikiem pokazuje sam znak: `\*` daje \*. Dla części znaków działają nazwy znane z HTML, na przykład `&nbsp;` (spacja, na której wiersz się nie łamie), `&copy;` (&copy;), `&rarr;` (&rarr;), `&times;` (&times;), a każdy znak można zapisać numerem, na przykład `&#8364;` (&#8364;).

## Czego nie ma {#unsupported}

- HTML. Poza `<br>` znaczniki są pokazywane jako tekst.
- Przypisów i list definicji.
- Tekstu pisanego od prawej do lewej.
