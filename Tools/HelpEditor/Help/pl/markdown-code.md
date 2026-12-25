# Kod {#top}

## Kod w zdaniu {#inline}

Pojedyncze znaki grawisu wyróżniają nazwę lub klawisz: `` `HelpContext` `` daje `HelpContext`. Jeżeli kod sam zawiera grawis, trzeba go otoczyć dwoma.

## Bloki kodu {#blocks}

Trzy znaki grawisu w osobnym wierszu zaczynają blok i kończą go. Nazwa języka za początkowymi włącza kolorowanie:

````markdown
```pascal
if Help.GoTopic('install') then
  Caption := 'Instalacja';
```
````

```pascal
if Help.GoTopic('install') then
  Caption := 'Instalacja';
```

Spacje i końce wierszy pozostają bez zmian, a znaczniki wewnątrz nie działają. Blokiem kodu są też wiersze wcięte o cztery spacje, ale bez języka.

Aby pokazać same znaki grawisu, trzeba na zewnątrz użyć ich więcej, jak w powyższym przykładzie, albo trzech tyld `~~~`.

## Języki {#languages}

| Język | Nazwy |
|---|---|
| Pascal | `pascal`, `delphi`, `pas`, `objectpascal`, `dpr`, `freepascal`, `fpc` |
| SQL | `sql`, `mysql`, `tsql`, `pgsql`, `postgresql`, `postgres`, `sqlite`, `plsql`, `firebird`, `interbase` |
| JSON | `json`, `jsonc`, `json5` |
| XML i HTML | `xml`, `html`, `htm`, `xhtml`, `svg`, `xaml`, `xsd`, `xsl`, `xslt`, `plist`, `dproj`, `groupproj` |
| INI | `ini`, `cfg`, `conf`, `properties`, `toml`, `reg` |

Kod w innym języku jest pokazywany bez kolorów. Kolorowanie wyłącza właściwość `HighlightCode` przeglądarki tekstu.

## Długie wiersze {#long}

Długie wiersze kodu nie są zawijane. Poszerzają całą stronę i pojawia się poziomy pasek przewijania. Najlepiej pisać krótkie wiersze albo ustawić w aplikacji `WrapCodeBlocks` na `True`.
