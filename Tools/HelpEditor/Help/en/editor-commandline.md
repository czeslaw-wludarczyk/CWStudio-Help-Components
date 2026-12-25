# Command line and settings {#top}

```
CWSHelpEditor.exe [folder or help.json] [switches]
```

A folder name with spaces needs quotation marks. Example:

```
CWSHelpEditor.exe "C:\Projects\My App\Help" -topic=install -check
```

## Switches {#switches}

| Switch | Effect |
|---|---|
| `-topic=id` | Selects the topic with this id |
| `-check` | Runs the check after loading |
| `-settings=file` | Uses another settings file |
| `-light`, `-dark` | Light or dark theme instead of the one of Windows |
| `-scale=percent` | Size of the interface, from 50 to 400. Window sizes are not remembered then |
| `-autoclose=ms` | Closes the editor after this time in milliseconds, for automatic tests |

## Settings file {#settings}

The settings are in `%APPDATA%\CWSHelpEditor\settings.ini`: the position and size of the window, the sizes of its parts, word wrap, the list of recent folders and the language of this help. The file can be deleted while the editor is closed. The editor then starts with the default values.

The help projects contain no settings of the editor.

## In the Tools menu of the IDE {#ide}

`Install.bat` of the component library builds the editor as `Tools\CWSHelpEditor.exe` and adds it to the menu of RAD Studio as **Tools > CWS Help Editor**. The entry can be changed in **Tools > Configure Tools**. A folder entered there as the parameter is opened at the start.

The exe needs no other files of the library and can be copied anywhere.
