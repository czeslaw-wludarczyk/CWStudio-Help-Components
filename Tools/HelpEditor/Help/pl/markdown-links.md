# Linki i obrazy {#top}

## Rodzaje linków {#links}

| Źródło | Dokąd prowadzi |
|---|---|
| `[Instalacja](topic:install)` | Do tematu o identyfikatorze `install` |
| `[Instalacja](topic:install#steps)` | Do nagłówka `steps` w tym temacie |
| `[Niżej](#steps)` | Do nagłówka w tym samym temacie |
| `[Instalacja](install.md#steps)` | To samo według nazwy pliku, względem pliku bieżącego tematu |
| `[Strona](https://example.com)` | Do strony internetowej, otwieranej w przeglądarce |
| `[E-mail](mailto:info@example.com)` | Do programu pocztowego |
| `[Opcje](app:options?page=general)` | Do działania w aplikacji |

Do linków między tematami najlepiej używać `topic:` z identyfikatorem. Taki link działa dalej, gdy plik trafi do innego folderu.

Adresy zaczynające się od `http://` lub `https://` stają się linkami bez żadnych znaczników. Działa też zapis `<https://example.com>`.

Za adresem można podać w cudzysłowie tekst dymka: `[Strona](https://example.com "Strona główna")`. Długi adres można zapisać osobno:

```markdown
Zob. [podręcznik][man].

[man]: https://example.com/a/long/address
```

## Linki do aplikacji {#app}

Link zaczynający się od `app:` trafia do aplikacji, która decyduje, co z nim zrobić. `app:options?page=general` przychodzi w zdarzeniu `OnAppLink` jako działanie `options` z parametrem `page=general`. Przykład jest w temacie [TCWSHelpViewer](topic:viewer#events). Bez obsługi tego zdarzenia kliknięcie nic nie robi.

## Kotwice {#anchors}

```markdown
## Instalacja na serwerze {#server}
```

Nazwa w `{#...}` może zawierać litery, cyfry oraz znaki `-`, `_`, `:` i `.`. Bez niej nazwa powstaje z nagłówka, tutaj `instalacja-na-serwerze`, a powtórzona nazwa dostaje numer.

> [!TIP] Wskazówka
> Warto nadać kotwicę każdemu nagłówkowi, do którego prowadzi link. Link przetrwa wtedy zmianę nagłówka i będzie taki sam w pomocy przetłumaczonej na inny język.

## Obrazy {#images}

```markdown
![Okno główne](img/main.png)
![Okno główne](img/main.png){width=480}
![Ikona](img/icon.png "Tytuł"){width=16 height=16}
```

- Ścieżka jest liczona względem pliku tematu.
- Tekst w nawiasach kwadratowych pojawia się, gdy obrazu nie da się wczytać.
- Rozmiar podaje się w pikselach, procentów nie ma. Gdy podana jest jedna wartość, druga wynika z proporcji. Nawias klamrowy musi stać zaraz za okrągłym, bez spacji.
- Obraz szerszy od tekstu jest zmniejszany.

W VCL i w FMX pewnym wyborem są PNG i JPG. Obraz staje się linkiem, gdy stoi w jego tekście: `[![Ikona](img/icon.png)](topic:index)`.
