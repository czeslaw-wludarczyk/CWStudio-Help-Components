# The components {#top}

CWSHelp shows help projects in Delphi 13 applications. VCL and FMX have components with the same names and nearly the same properties, in different units.

## Which component for what {#which}

| Task | Component |
|---|---|
| Open the help in its own window, with F1 or from a menu | [TCWSHelpManager](topic:manager) |
| Show the whole help inside a form, with contents and search | [TCWSHelpContainer](topic:container) |
| Show a single Markdown text, for example a list of changes | [TCWSHelpViewer](topic:viewer) |

They are on the palette page **CWS Help**. A form can use several of them at once.

## Units {#units}

| Component | VCL | FMX |
|---|---|---|
| `TCWSHelpManager`, `TCWSHelpForm` | `CWS.Help.Vcl.HelpForm` | `CWS.Help.Fmx.HelpForm` |
| `TCWSHelpContainer` | `CWS.Help.Vcl.Container` | `CWS.Help.Fmx.Container` |
| `TCWSHelpViewer` | `CWS.Help.Vcl.Viewer` | `CWS.Help.Fmx.Viewer` |

The event types are in `CWS.Help.Core.Viewer` and `CWS.Help.Core.Document`, the style presets `hspLight` and `hspDark` in `CWS.Help.Core.Style`, the languages `hlgEnglish`, `hlgPolish` and `hlgSystem` in `CWS.Help.Core.Texts`. Do not use the VCL and the FMX units together in one unit: the class names are the same.

## Installation {#install}

1. Close RAD Studio.
2. Run `Install.bat` in the folder of the library.
3. Start RAD Studio. The components are on the palette, the help editor is in the menu **Tools > CWS Help Editor**.

The installer builds the packages for Win32 and Win64, registers them in the IDE and adds the library paths. `Install.bat -Uninstall` removes these entries again, the built files stay.

After moving the library to another folder run `Install.bat` again.

## Packages {#packages}

| Package | Content |
|---|---|
| `CWSHelpCore` | The common part without VCL and FMX: Markdown, projects, search |
| `CWSHelpVcl`, `CWSHelpFmx` | The components |
| `dclCWSHelpVcl`, `dclCWSHelpFmx` | Design-time packages for the IDE |
| `CWSHelpVclFluent` | The Fluent look for VCL, needs the CWStudio Components Library |
| `CWSHelpFmxWinUI` | The WinUI 3 look for FMX, needs the CWStudio FMX Components Library |

The last two are optional, see [Looks](topic:looks). The installer skips them when the library they need is not installed. The help editor also needs the FMX library to be built.

## In the form designer {#designer}

The viewer and the container show the real content on the form. After the files were changed, choose **Reload help** from the context menu of the component. The manager does nothing in the designer, also with `Active = True`.

> [!NOTE]
> The button with three dots stores a full path, which does not exist on other computers. Set the path in `OnCreate` of the form, as in the quick starts, or use a [resource in the exe](topic:packaging#resource).
