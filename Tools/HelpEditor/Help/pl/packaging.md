# Dołączanie pomocy do aplikacji {#top}

Pomoc można dostarczyć na trzy sposoby. Teksty tematów są w każdym z nich takie same.

| Sposób | Właściwość | Kiedy się sprawdza |
|---|---|---|
| Folder obok exe | `ContentPath` | Podczas pracy nad programem, teksty można zmieniać bez budowania |
| Plik zip | `ContentPath` | Jeden plik obok exe |
| Zasób w exe | `ResourceName` | Nie trzeba niczego kopiować, pomoc zawsze pasuje do programu |

## Plik zip {#zip}

Tworzy go w edytorze **File > Export as zip...**. Przy automatycznym budowaniu to samo zrobi PowerShell:

```
powershell -NoProfile -Command "Compress-Archive -Path 'Help\*' -DestinationPath 'HelpPack.zip' -Force"
```

> [!IMPORTANT] Ważne
> `help.json` musi leżeć na najwyższym poziomie archiwum, a nie w podfolderze. Dlatego pakuje się `Help\*`, czyli zawartość folderu, a nie sam folder.

Można też użyć klasy z biblioteki, na przykład w małym programie konsolowym:

```pascal
program PackHelp;

{$APPTYPE CONSOLE}

uses
  System.SysUtils, CWS.Help.Core.Pack;

begin
  try
    TCWSHelpPacker.PackFolder('Help', 'HelpPack.zip');
  except
    on E: Exception do
    begin
      Writeln(E.Message);
      ExitCode := 1;
    end;
  end;
end.
```

Aplikacja wczytuje potem archiwum:

```pascal
HelpManager.ContentPath := ExtractFilePath(ParamStr(0)) + 'HelpPack.zip';
HelpManager.Active := True;
```

## Zasób w exe {#resource}

1. Utworzyć `HelpPack.zip`, jak opisano wyżej.
2. Utworzyć plik tekstowy `HelpPack.rc` z tym wierszem:

   ```
   HELPPACK RCDATA "HelpPack.zip"
   ```

3. Skompilować go poleceniem `brcc32 HelpPack.rc`. Powstanie `HelpPack.res`.
4. Dołączyć go w pliku projektu (`.dpr`):

   ```pascal
   {$R 'HelpPack.res'}
   ```

5. Zamiast ścieżki podać nazwę zasobu:

   ```pascal
   HelpManager.ResourceName := 'HELPPACK';
   HelpManager.Active := True;
   ```

`ResourceName` ma także `TCWSHelpContainer`. Kroki są takie same w VCL i w FMX.

Po zmianie pomocy trzeba ponownie utworzyć archiwum i plik `.res`, a potem zbudować program. Edytor formularzy nie pokaże treści zasobu, bo zasób istnieje dopiero w gotowym programie.

## Dwa języki {#languages}

Dla każdego języka tworzy się osobny projekt z tymi samymi identyfikatorami, nazwami plików i numerami kontekstu. Kod aplikacji pozostaje wtedy ten sam, zmienia się tylko nazwa zasobu:

```pascal
if UsePolish then
  HelpManager.ResourceName := 'HELP_PL'
else
  HelpManager.ResourceName := 'HELP_EN';
```

Zmiana `ResourceName` lub `ContentPath` w aktywnym managerze wczytuje nową treść. Tak działa również ta pomoc.
