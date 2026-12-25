# Sprawdzanie projektu {#top}

**File > Check** (sprawdź, `F7`) szuka błędów w całym projekcie i pokazuje ich listę pod tekstem.

![Lista problemów](img/editor-issues.png)

Sprawdzane są pliki na dysku. Jeżeli są niezapisane zmiany, edytor proponuje, by je najpierw zapisać. Po wybraniu **Check without saving** (sprawdź bez zapisywania) wynik dotyczy ostatnio zapisanego stanu.

Dwukrotne kliknięcie wiersza albo `Enter` otwiera temat i zaznacza właściwe miejsce. Pozycje oznaczone *(project)* dotyczą całego projektu, a nie jednego tematu. **View > Issues** (problemy) pokazuje i ukrywa listę.

## Co jest sprawdzane {#checked}

| Waga | Problem | Co zrobić |
|---|---|---|
| Error (błąd) | Brakuje pliku tematu | Przywrócić plik albo poprawić pole **File** |
| Error (błąd) | Dwa tematy mają ten sam identyfikator | Zmienić jeden z nich |
| Error (błąd) | Temat startowy nie istnieje | Zaznaczyć **Home topic** u innego tematu |
| Error (błąd) | Link nie prowadzi do żadnego tematu | Poprawić identyfikator w linku |
| Error (błąd) | Link prowadzi do nieistniejącego nagłówka | Poprawić część za `#` albo nadać nagłówkowi taką [kotwicę](topic:markdown-links#anchors) |
| Error (błąd) | Brakuje obrazu | Skopiować go do folderu albo poprawić ścieżkę |
| Warning (ostrzeżenie) | Dwa tematy używają tego samego pliku | To zwykle pomyłka w polu **File** |
| Warning (ostrzeżenie) | Numer kontekstu jest użyty dwa razy | F1 może otworzyć tylko jeden z tych tematów |
| Warning (ostrzeżenie) | Pliku Markdown nie ma w spisie treści | Dodać dla niego temat albo usunąć plik |

## Co nie jest sprawdzane {#not-checked}

- Linki do stron internetowych i adresy e-mail.
- Linki postaci `app:`, które rozumie tylko aplikacja.
- Linki do plików innych niż Markdown.
- Zgodność numerów kontekstu z numerami w aplikacji.

Sprawdzanie można też uruchomić z wiersza poleceń, zob. [Wiersz poleceń](topic:editor-commandline).
