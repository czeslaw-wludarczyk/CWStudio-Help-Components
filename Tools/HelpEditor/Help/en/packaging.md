# Packaging the help {#top}

There are three ways to deliver a help. The text of the topics is the same in all of them.

| Way | Property | Good for |
|---|---|---|
| Folder next to the exe | `ContentPath` | Development, texts can be changed without a build |
| Zip file | `ContentPath` | One file next to the exe |
| Resource in the exe | `ResourceName` | Nothing to copy, the help always fits the program |

## Zip file {#zip}

**File > Export as zip...** in the editor writes it. For an automatic build the same can be done with PowerShell:

```
powershell -NoProfile -Command "Compress-Archive -Path 'Help\*' -DestinationPath 'HelpPack.zip' -Force"
```

> [!IMPORTANT]
> `help.json` must be at the top of the archive, not in a subfolder. So pack `Help\*`, the content of the folder, not the folder itself.

Or with a class of the library, for example in a small console program:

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

The program then loads the archive:

```pascal
HelpManager.ContentPath := ExtractFilePath(ParamStr(0)) + 'HelpPack.zip';
HelpManager.Active := True;
```

## Resource in the exe {#resource}

1. Create `HelpPack.zip` as above.
2. Write a text file `HelpPack.rc` with this line:

   ```
   HELPPACK RCDATA "HelpPack.zip"
   ```

3. Compile it with `brcc32 HelpPack.rc`. The result is `HelpPack.res`.
4. Link it in the project file (`.dpr`):

   ```pascal
   {$R 'HelpPack.res'}
   ```

5. Set the name instead of a path:

   ```pascal
   HelpManager.ResourceName := 'HELPPACK';
   HelpManager.Active := True;
   ```

`TCWSHelpContainer` has `ResourceName` too. The steps are the same in VCL and in FMX.

After a change of the help create the archive and the `.res` file again and build the program. The form designer cannot show the content of a resource, because the resource exists only in the finished program.

## Two languages {#languages}

Make one project per language with the same ids, file names and context numbers. The code of the application then stays the same, only the name of the resource changes:

```pascal
if UsePolish then
  HelpManager.ResourceName := 'HELP_PL'
else
  HelpManager.ResourceName := 'HELP_EN';
```

A change of `ResourceName` or `ContentPath` of an active manager loads the other content. This help works in the same way.
