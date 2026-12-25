# CWSHelp editor help {#top}

CWSHelp shows help written in Markdown inside Delphi applications, VCL and FMX. It has two parts, and this help describes both:

- the **help editor**, the program in which the topics of a help are written and put in order,
- the **components**, which show the help in an application and open it with F1.

This help is itself a normal help project: it can be opened and changed in the editor, and the FMX components show it.

![Main window of the help editor](img/editor-window.png)

## Where to start {#start}

| Task | Topic |
|---|---|
| Create or open a help project | [Projects](topic:editor-projects) |
| Add, move and remove topics | [Topics and the contents tree](topic:editor-topics) |
| Look up how something is written in Markdown | [Text, headings and lists](topic:markdown-basics) |
| Find broken links before a release | [Checking a project](topic:editor-check) |
| Show help in a VCL application | [Quick start for VCL](topic:quickstart-vcl) |
| Show help in an FMX application | [Quick start for FMX](topic:quickstart-fmx) |
| Put the help into the exe file | [Packaging the help](topic:packaging) |

## From an empty folder to F1 {#path}

1. In the editor choose **File > New project...** and pick an empty folder.
2. Add topics with **Topic > New topic...** and write the texts.
3. Give the topics that F1 is to open a number in the field **Contexts**, for example `200`.
4. Save with `Ctrl+S` and run the check with `F7`.
5. In the application put a `TCWSHelpManager` on the main form and set `HelpContext` of a control to the same number.

The steps in the application are described in [Quick start for VCL](topic:quickstart-vcl) and [Quick start for FMX](topic:quickstart-fmx).

## Terms {#terms}

| Term | Meaning |
|---|---|
| Project | A folder with the file `help.json` and the texts of the topics |
| Topic | One page of the help: a title, an id and a Markdown file (`.md`) |
| Group | An entry of the contents without a text of its own. It only holds other topics together |
| Context | A whole number that connects a topic with `HelpContext` of a control |
| Anchor | The name of a heading. A link can lead straight to it |
