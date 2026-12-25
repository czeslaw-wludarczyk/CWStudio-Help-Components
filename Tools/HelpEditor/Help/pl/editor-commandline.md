# Wiersz poleceń i ustawienia {#top}

```
CWSHelpEditor.exe [folder lub help.json] [przełączniki]
```

Nazwa folderu ze spacjami wymaga cudzysłowu. Przykład:

```
CWSHelpEditor.exe "C:\Projects\My App\Help" -topic=install -check
```

## Przełączniki {#switches}

| Przełącznik | Działanie |
|---|---|
| `-topic=id` | Wybiera temat o tym identyfikatorze |
| `-check` | Po wczytaniu uruchamia sprawdzanie |
| `-settings=plik` | Używa innego pliku ustawień |
| `-light`, `-dark` | Jasny lub ciemny wygląd zamiast ustawionego w Windows |
| `-scale=procent` | Rozmiar interfejsu, od 50 do 400. Rozmiary okna nie są wtedy zapamiętywane |
| `-autoclose=ms` | Zamyka edytor po podanym czasie w milisekundach, do testów automatycznych |

## Plik ustawień {#settings}

Ustawienia są w pliku `%APPDATA%\CWSHelpEditor\settings.ini`: położenie i rozmiar okna, rozmiary jego części, zawijanie wierszy, lista ostatnich folderów i język tej pomocy. Gdy edytor jest zamknięty, plik można usunąć. Edytor uruchomi się wtedy z wartościami domyślnymi.

Projekty pomocy nie zawierają żadnych ustawień edytora.

## W menu Tools środowiska IDE {#ide}

`Install.bat` z biblioteki komponentów buduje edytor jako `Tools\CWSHelpEditor.exe` i dodaje go do menu RAD Studio jako **Tools > CWS Help Editor**. Pozycję można zmienić w **Tools > Configure Tools**. Folder podany tam jako parametr zostanie otwarty przy starcie.

Plik exe nie potrzebuje innych plików biblioteki i można go skopiować w dowolne miejsce.
