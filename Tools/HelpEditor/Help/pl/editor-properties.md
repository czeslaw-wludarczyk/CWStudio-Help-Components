# Właściwości tematu {#top}

Panel w lewym dolnym rogu pokazuje właściwości wybranego tematu.

## Pola {#fields}

| Pole | Znaczenie |
|---|---|
| **Title** (tytuł) | Nazwa w spisie treści. Nagłówek w tekście jest od niej niezależny i nie zmienia się razem z nią |
| **Id** (identyfikator) | Nazwa, której używają linki (`topic:id`) i aplikacja. Musi być niepowtarzalna, a wielkość liter nie ma znaczenia |
| **File** (plik) | Plik Markdown względem folderu pomocy, na przykład `guide/setup.md`. Grupa ma to pole puste |
| **Contexts** (konteksty) | Liczby całkowite dla `HelpContext`, oddzielone przecinkami, średnikami lub spacjami, na przykład `200, 201` |
| **Keywords** (słowa kluczowe) | Po jednym w wierszu. Służą właściwości `HelpKeyword` w aplikacji |
| **Home topic** (temat startowy) | Strona, na której pomoc się otwiera |

Identyfikator nie może zawierać spacji ani znaków `# ? : \ ( ) < > "`. Nazwa pliku musi kończyć się na `.md` lub `.markdown` i wskazywać miejsce wewnątrz folderu pomocy.

Tematu startowego nie wyłącza się, tylko przenosi: trzeba wybrać inny temat i zaznaczyć pole u niego. Grupa nie może być tematem startowym.

## Zatwierdzanie zmian {#apply}

**Apply** (zastosuj) albo `Enter` zatwierdza wpisane wartości, a **Revert** (przywróć) albo `Esc` przywraca poprzednie. W polu **Keywords** `Enter` zaczyna nowy wiersz, więc tam trzeba użyć przycisku.

Wartości są zatwierdzane także przy wyborze innego tematu oraz przed zapisem, sprawdzaniem i przenoszeniem. Jeżeli coś się nie zgadza, edytor pozostaje przy tym temacie i podaje przyczynę nad polami.

Na dysk zmiany trafiają przy najbliższym zapisie.

## Zmiana pliku {#file}

| Zmiana | O co pyta edytor |
|---|---|
| Nowy plik już istnieje | Czy użyć tekstu z tego pliku |
| Nowego pliku nie ma | **Rename** (zmień nazwę) zabiera dotychczasowy tekst, **Start a new file** (zacznij nowy plik) zaczyna od pustego |
| Pole zostało wyczyszczone | Czy zrobić z tematu grupę. Plik nie zostaje usunięty |

Po wybraniu **Rename** stary plik znika przy zapisie projektu, chyba że używa go inny temat albo zmienił go inny program.

## Aktualizacja linków {#links}

Po zmianie identyfikatora lub pliku linki w innych tematach mogłyby prowadzić donikąd. Edytor podaje ich liczbę i pyta:

| Odpowiedź | Skutek |
|---|---|
| **Update** (zaktualizuj) | Poprawia linki we wszystkich tematach. Jeżeli tekst przechodzi do innego folderu, poprawia też jego własne linki względne i ścieżki obrazów |
| **Leave** (pozostaw) | Zmienia tylko właściwość. Niedziałające linki wykaże [sprawdzanie](topic:editor-check) |
| **Cancel** (anuluj) | Nic się nie zmienia |

Poprawione teksty są zapisywane przy najbliższym zapisie, a zmianę w każdym z nich można cofnąć w jego własnym temacie. Edytor wymienia pliki, których nie udało się poprawić.

> [!NOTE] Uwaga
> Edytor widzi tylko projekt pomocy. Jeżeli identyfikator albo numer występuje w kodzie programu, na przykład w `ShowTopic('install')`, trzeba go zmienić także tam.
