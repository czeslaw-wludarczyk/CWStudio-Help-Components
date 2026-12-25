# Linki i obrazy w edytorze {#top}

Zapis linków i obrazów opisuje temat [Linki i obrazy](topic:markdown-links). Poniższe polecenia tworzą go same.

## Link do tematu {#topic}

1. Zaznaczyć tekst, który ma być linkiem, albo ustawić kursor.
2. Wybrać **Insert > Link to topic...** (link do tematu, `Ctrl+Shift+K`).
3. Wpisać część tytułu lub identyfikatora, aby skrócić listę. `Up` i `Down` zmieniają wybraną pozycję.
4. Jeżeli link ma otwierać konkretne miejsce, wybrać nagłówek z listy **Heading**.
5. Wybrać **Insert** (wstaw).

Wynik wygląda tak:

```markdown
Zob. [Właściwości tematu](topic:editor-properties#links).
```

Bez zaznaczenia tekstem linku staje się tytuł tematu albo treść nagłówka. Grup nie ma na liście, bo nie mają strony.

## Link do strony internetowej {#web}

**Insert > Link** (`Ctrl+K`) zmienia zaznaczony tekst w link i zaznacza `https://`, więc można od razu wpisać lub wkleić adres.

## Obrazy {#images}

**Insert > Image...** (obraz) pyta o plik i wstawia go ze ścieżką względną. Obraz spoza folderu pomocy musi zostać do niego skopiowany: edytor o to pyta i umieszcza go w folderze `img`. Jeżeli nazwa jest zajęta, kopia dostaje inną.

> [!NOTE] Uwaga
> Kopia powstaje od razu, a nie przy najbliższym zapisie. Pozostaje w folderze nawet wtedy, gdy tekst nie zostanie zapisany.

Tekst w nawiasach kwadratowych pojawia się, gdy brakuje obrazu. Rozmiar można dopisać ręcznie za nawiasem zamykającym:

```markdown
![Okno ustawień](img/settings.png){width=480}
```
