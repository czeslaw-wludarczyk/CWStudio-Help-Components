# Okno edytora {#top}

![Okno z otwartym projektem](img/editor-window.png)

## Części okna {#parts}

| Część | Do czego służy |
|---|---|
| Menu i przyciski u góry | Wszystkie polecenia. Przyciski po prawej powtarzają najczęstsze: **New project** (nowy projekt), **Open folder** (otwórz folder), **Save** (zapisz), **Check** (sprawdź), **Export as zip** (eksport do zip) |
| Drzewo spisu treści, u góry po lewej | Tematy w takiej kolejności i zagnieżdżeniu, jakie zobaczy czytelnik, zob. [Tematy](topic:editor-topics) |
| Właściwości, u dołu po lewej | Tytuł, identyfikator, plik, konteksty i słowa kluczowe wybranego tematu, zob. [Właściwości tematu](topic:editor-properties) |
| Tekst, pośrodku | Tekst wybranego tematu w Markdownie, zob. [Pisanie tekstu](topic:editor-text) |
| Podgląd, po prawej | Temat w postaci, w jakiej zobaczy go czytelnik, zob. [Podgląd](topic:editor-preview) |
| Panel pod tekstem | Wyniki sprawdzania albo szukania we wszystkich tematach. Pojawia się, gdy jest co pokazać |
| Pasek stanu | Nazwa pliku, kodowanie i końce wierszy, położenie kursora i komunikaty |

Granice między częściami można przeciągać myszą. Edytor pamięta rozmiary, położenie okna i stan polecenia **Word wrap** (zawijanie wierszy).

Gdy okno jest za wąskie na wszystkie przyciski, te, które się nie mieszczą, trafiają pod przycisk z trzema kropkami na końcu rzędu.

## Pasek tytułu i oznaczenia {#marks}

Pasek tytułu pokazuje tytuł projektu i jego folder. Gwiazdka przed tytułem oznacza niezapisane zmiany. W drzewie spisu treści:

- kropka oznacza temat z niezapisanymi zmianami,
- domek oznacza temat startowy,
- półgruba nazwa to grupa, czyli pozycja bez tekstu.

Polecenie, którego w danej chwili nie można użyć, jest wyszarzone. Na przykład **Move up** (przesuń w górę) jest wyszarzone przy pierwszym temacie na danym poziomie.

## Ta pomoc {#help}

**Help > Help contents** albo `F1` otwiera tę pomoc na temacie o tej części okna, która ma fokus: o drzewie, właściwościach, tekście, pasku szukania i jego wynikach, liście problemów albo podglądzie. Gdy fokus jest gdzie indziej, otwiera się strona startowa.

**Help > English** i **Help > Polski** wybierają język i otwierają pomoc. Jeżeli okno pomocy jest już otwarte, pozostaje na tym samym temacie. Wybór jest zapamiętywany. Dopóki język nie zostanie wybrany, pomoc dopasowuje się do Windows: w polskim systemie jest po polsku, w każdym innym po angielsku.

Pomoc jest zawarta w pliku programu, więc jest dostępna także wtedy, gdy na inny komputer skopiuje się samo exe. Okno pomocy też dopasowuje się do tego wyboru. Menu i komunikaty edytora są zawsze po angielsku.

## Jasny i ciemny wygląd {#theme}

Edytor stosuje tryb aplikacji ustawiony w Windows, jasny lub ciemny. Przełączniki `-light` i `-dark` ustalają go na stałe, zob. [Wiersz poleceń](topic:editor-commandline).
