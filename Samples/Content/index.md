# CWSHelp VCL demo {#top}

![CWS Help logo](img/logo.png){height=48}

Welcome to the **VCL** viewer of *CWSHelp*. The manual is written in Markdown and drawn with
Direct2D and DirectWrite (or GDI as a fallback). Select text with the mouse, copy it with `Ctrl+C`,
zoom with `Ctrl` + mouse wheel, and search with `Ctrl+F`.

## Navigation {#navigation}

- Open the [full feature example](topic:example) (a second topic).
- Jump to a heading of the same topic: [Images](#images) or [Tables](#tables).
- Open [the Installation guide](topic:install#requirements) at a given heading.
- Call the application: [Open the options dialog](app:options?page=general&mode=demo).
- External link: [Embarcadero](https://www.embarcadero.com "Delphi home page")

> [!TIP]
> Use the **Back** and **Forward** buttons (or `Alt+Left` / `Alt+Right`) to move through the history.

## Images {#images}

A PNG with an inline icon ![icon](img/icon.png){width=20 height=20} inside a sentence, then a block image:

![Main window of the sample application](img/main-window.png "The main window"){width=420}

A JPEG image:

![JPEG sample](img/photo.jpg){width=240}

## Lists

1. First step
2. Second step with **bold** text
   - nested bullet
   - another bullet
3. Third step

- [x] Install the application
- [ ] Configure the database

## Tables {#tables}

| Shortcut | Action          | Available |
|:---------|:----------------|:---------:|
| `F1`     | Context help    |    yes    |
| `Ctrl+F` | Find in topic   |    yes    |
| `F3`     | Find next       |    yes    |
| `Ctrl+P` | Print the topic |    no     |

## Code

```pascal
procedure TMainForm.ShowHelp;
begin
  HelpContainer.ContentFolder := 'Content';
  HelpContainer.GoHome;
end;
```

A very long line to show wrapping or horizontal scrolling: `function VeryLongFunctionName(const FirstParameter: string; const SecondParameter: Integer; var ThirdParameter: Double): Boolean;`

> [!NOTE]
> This is a note callout.

> [!WARNING] Be careful
> Warnings have their own colours and an optional custom title.

> [!IMPORTANT]
> Important information.

> [!CAUTION]
> A caution callout.

> A plain block quote with *emphasis*.

---

*End of the VCL demo page.*
