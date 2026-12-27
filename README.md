# CWSHelp

[![RAD Studio 13](https://img.shields.io/badge/RAD%20Studio-13-E62431?logo=delphi&logoColor=white)](#requirements)
![Frameworks: VCL and FMX](https://img.shields.io/badge/frameworks-VCL%20%7C%20FMX-0078D4)
[![License: MIT with attribution](https://img.shields.io/badge/license-MIT%20with%20attribution-green)](LICENSE)
[![Website](https://img.shields.io/badge/website-CWStudio-6B4426.svg)](https://czeslaw-wludarczyk.github.io/product.html?id=help)
[![Donate: PayPal](https://img.shields.io/badge/donate-PayPal-00457C.svg?logo=paypal)](https://paypal.me/czeslaw80)

CWSHelp is a native help and manual viewer for Delphi applications. It works in **VCL and FMX**
on Windows, macOS and Linux. You write the content in Markdown with a few extensions. The library
parses it into a document tree, lays it out with its own engine and draws it through an abstract
canvas. It does not use Skia, a browser or any third-party library. The optional WinUI 3 / Fluent looks and the
help editor use the other CWStudio libraries, see [Requirements](#requirements).

The repository contains the framework-independent **Core** (Markdown parser, layout engine,
styles; Phase 1), the VCL and FMX viewers (Phase 2) and the services of Phase 3: content
sources (folder, zip, resource), help projects with a table of contents (`help.json`), full-text
search, F1 / `System.HelpIntfs` integration, syntax highlighting of code blocks, ready-made
container controls (toolbar, contents tree, search), help-window managers, design-time packages
and demo applications for both frameworks.

![The help editor: contents tree, Markdown text and live preview](Docs/Images/editor-light.png)

**Only want the help editor?** Download the ready-made editor for 64-bit Windows from the
[latest release](https://github.com/czeslaw-wludarczyk/CWStudio-Help-Components/releases/latest):
unpack and run it. It needs no RAD Studio and no other library.

## Screenshots

| Light | Dark |
|---|---|
| ![FMX, WinUI 3 look, light theme](Docs/Images/fmxwinui-light.png) | ![FMX, WinUI 3 look, dark theme](Docs/Images/fmxwinui-dark.png) |
| ![VCL, Fluent look, light theme](Docs/Images/vclfluent-light.png) | ![VCL, Fluent look, dark theme](Docs/Images/vclfluent-dark.png) |

| VCL, native look (no other library) | FMX, built-in look (no other library) |
|---|---|
| ![VCL demo with the native look](Docs/Images/vcl-light.png) | ![FMX demo with the built-in look](Docs/Images/fmx-light.png) |

## Requirements

* **Delphi 13 (RAD Studio 37.0)**.
* The help components themselves (`CWSHelpCore`, `CWSHelpVcl`, `CWSHelpFmx` and their design-time packages) need
  **no other library**.
* **Building the help editor** and the two modern looks need the other CWStudio libraries. Both are free and
  open source; install the ones you need **before** you run `Install.bat`. The ready-made editor of the
  [latest release](https://github.com/czeslaw-wludarczyk/CWStudio-Help-Components/releases/latest) needs none:

| You want | CWS FMX Components | CWS VCL Components |
|---|---|---|
| The components in the native VCL or built-in FMX look | not needed | not needed |
| **The help editor built by `Install.bat`** (`Tools\CWSHelpEditor.exe`, **Tools > CWS Help Editor**) | **required** | not needed |
| The WinUI 3 look in FMX (`CWSHelpFmxWinUI`), FmxWinUIDemo | **required** | not needed |
| The Fluent look in VCL (`CWSHelpVclFluent`), VclFluentDemo | not needed | **required** |

* CWS FMX Components: [CWStudio-FMX-Components-Library](https://github.com/czeslaw-wludarczyk/CWStudio-FMX-Components-Library)
* CWS VCL Components: [CWStudio-Components-Library](https://github.com/czeslaw-wludarczyk/CWStudio-Components-Library)

Without them the installer skips only the parts that need them and says so. Install the library later and run
`Install.bat` again to add them.

**Status: Phases 1-3 are done.**

| Phase | Scope | State |
|---|---|---|
| 1 | Core: Markdown parser, layout engine, styles, abstract canvas | done |
| 2 | VCL and FMX viewer controls (`TCWSHelpViewer`) | done |
| 3 | Content sources, `help.json` project, search, F1 integration, highlighting, containers, managers, packages, demos | done |

## Project layout

```
Source\Core      framework independent engine (RTL only)          CWS.Help.Core.*
Source\Vcl       VCL adapter: canvas, viewer, container, help form/manager, Reg
Source\Vcl\Fluent Fluent look of the VCL controls (needs the CWStudio Components Library)
Source\Fmx       FMX adapter: canvas, viewer, container, help form/manager, platform, Reg
Source\Fmx\WinUI WinUI 3 look of the FMX controls (needs the CWStudio FMX Components Library)
Source\Design    Property and component editors of both design packages (one include file)
Source\Design\Res Palette icons of both design packages (`MakeIcons.ps1` draws them and writes the .dcr)
Packages         CWSHelpCore / CWSHelpVcl / CWSHelpFmx / CWSHelpVclFluent / CWSHelpFmxWinUI (runtime), dclCWSHelpVcl / dclCWSHelpFmx (design-time)
Tests            console test runner for the Core (CWSHelpCoreTests.dpr, no DUnitX)
Samples          Content\ (sample help project), HelpPack.zip (generated), VclDemo\, VclFluentDemo\, FmxDemo\, FmxWinUIDemo\
Tools\HelpEditor the help editor (FMX, needs the CWStudio FMX Components Library); its Release exe goes to Tools\
CWSHelpComponents.groupproj  all packages and the help editor for the IDE
Install.bat      builds the packages and the help editor and installs them into RAD Studio (Install.ps1)
build.bat        builds, demos, tests and the help editor for developers; output goes to build\
```

## Installation

See [Requirements](#requirements) first: building the help editor needs the CWStudio FMX Components Library. Put the repository into any folder and close the IDE.

### One step: Install.bat

Run `Install.bat`. It

1. finds RAD Studio in the registry and stops if the IDE is running,
2. builds all packages for Win32 and Win64 (DCUs go to `Lib\<platform>\Release`, BPL and DCP files to
   the package folders set in the IDE options),
3. builds the help editor, `Tools\CWSHelpEditor.exe` (Win64, or Win32 when that is not possible),
4. saves a `.reg` backup of the keys it changes (`%LOCALAPPDATA%\CWStudio\Help-Installer\Backup`),
5. registers `dclCWSHelpVcl` and `dclCWSHelpFmx` in the 32-bit and the 64-bit IDE,
6. adds `Lib\$(Platform)\Release` to the library **Search Path** and the source folders to the
   **Browsing Path**, for Win32 and Win64. All other entries stay as they are,
7. adds the help editor to the **Tools** menu of the IDE.

The components are on the palette page **CWS Help**, the help editor is in **Tools > CWS Help
Editor**. Running it again changes nothing. After moving the repository run it again: the old paths are
replaced. Remove everything with `Install.bat -Uninstall` (the files stay, also `Tools\CWSHelpEditor.exe`).

| Option | Effect |
|---|---|
| `-Uninstall` | removes the registered packages, the paths and the Tools menu entry |
| `-SkipBuild` | changes only the registry; the packages must have been built, the help editor is added to the Tools menu when its exe exists |
| `-Config Debug` | builds Debug; the DCUs go to `Lib\<platform>\Debug`, which is added to **Debug DCU Path** instead of the Search Path. The help editor is always built as Release |
| `-BdsVersion 37.0` | RAD Studio version (default: 37.0, otherwise the newest installed) |
| `-BackupDir folder` | folder for the registry backup |
| `-RegistryProfile name` | the registry profile of `bds.exe -r name` instead of the normal one |
| `-OutputDir folder` | BPL and DCP files go to this folder, the help editor to its subfolder `Tools` (for tests, the IDE does not know the package folders) |

The two packages with another look need the packages of another library:

| Package | Needs |
|---|---|
| `CWSHelpVclFluent` (VCL, Fluent look) | `CWStudio_ComponentsRT` of the CWStudio Components Library (VCL) |
| `CWSHelpFmxWinUI` (FMX, WinUI 3 look) | `CWSFMXComponents` of the CWStudio FMX Components Library |

When the library is not installed for a platform (its `.dcp` is neither in the DCP folder nor on the
Search Path), the installer skips only that package for that platform and says so. Install the library
and run `Install.bat` again to add it. `CWStudio_ComponentsRT` must have been built for Win64 too to get
the Fluent look for Win64.

The help editor needs the CWStudio FMX Components Library too: its `Lib` folder must be on the Search Path
of the IDE. Without the library, or when the build fails, the installer says so and installs everything
else. Close the editor before you run the installer: a running exe cannot be replaced and is kept.

The menu entry can be changed in **Tools > Configure Tools**. When you point it to your own copy of the
editor, the installer and `-Uninstall` leave it alone as long as that file exists. When the IDE has never
been started there is no list of tools yet: start it once, close it and run `Install.bat` again.

### By hand: CWSHelpComponents.groupproj

1. Open `CWSHelpComponents.groupproj` in the IDE. **Without one of the two libraries** first remove
   `CWSHelpVclFluent` and/or `CWSHelpFmxWinUI` and `CWSHelpEditor` from the group (right click >
   **Remove Project**) and do not save the group: nothing else needs them.
2. Choose the **Release** configuration and build all projects for Windows 32-bit, then for Windows 64-bit.
3. Right click `dclCWSHelpVcl` > **Install**, then the same with `dclCWSHelpFmx`. The 32-bit IDE installs the
   Win32 package, the 64-bit IDE the Win64 package. Both packages can be installed side by side; the
   VCL designer shows the VCL classes, the FMX designer the FMX classes.
4. In **Tools > Options > Language > Delphi > Library** add `Lib\$(Platform)\Release` (full path) to the
   **Library path** and `Source\Core`, `Source\Vcl`, `Source\Vcl\Fluent`, `Source\Fmx`, `Source\Fmx\WinUI`
   to the **Browsing path**, for both platforms.

`CWSHelpVclFluent` is an exception: the group project puts its BPL and DCP files into `Lib\<platform>\<config>`, not
into the package folders of the IDE. `CWStudio_ComponentsRT` is an "always build" package: when its source
folder is on the library path, a build in the IDE compiles it again as well, and in the package folder that
would replace the installed one. `Install.bat` does not use the library path and avoids this.

The runtime packages have the `$LIBSUFFIX AUTO` suffix, so they match the IDE version. Applications link
the units statically or use run-time packages.

## Architecture

```
 Markdown text
      │  TCWSHelpMarkdownParser (block parser + inline parser)
      ▼
 TCWSHelpDocument (AST, parent owns children)
      │  TCWSHelpLayout.Build(Document, StyleSheet, Canvas, Width)
      ▼
 Display list: runs, lines, decorations, bands, links, anchors, plain text
      │  Paint / HitTest / selection / FindText / GetAnchorY
      ▼
 ICWSHelpCanvas  ◄── implemented by the VCL / FMX adapters
```

The Core units use only the RTL (`System.*`). They never use `Vcl.*` or `FMX.*`.

| Unit | Purpose |
|---|---|
| `CWS.Help.Core.Types` | `TCWSHelpFont` (family, size in pt, styles, `TAlphaColor`), `TCWSHelpTextMetrics`, `TCWSHelpTokenKind`, colour helpers |
| `CWS.Help.Core.Document` | AST nodes (`TCWSHelpDocument`, `TCWSHelpHeading`, ... `TCWSHelpLink`, `TCWSHelpImage`), `TCWSHelpLinkTarget` URL classification, `Walk`, `PlainText`, `Dump` |
| `CWS.Help.Core.InlineParser` | Inline Markdown: emphasis (CommonMark delimiter algorithm), code spans, links/images, references, autolinks, entities, breaks |
| `CWS.Help.Core.Parser` | Block Markdown (CommonMark open-block algorithm), tables, callouts, heading ids, `TCWSHelpMarkdownParser` |
| `CWS.Help.Core.Style` | `TCWSHelpElementStyle`, `TCWSHelpStyleSheet` (Light/Dark presets, JSON, `OnChange`) |
| `CWS.Help.Core.Viewer` | Shared API of the VCL and FMX controls: event types (`TCWSHelpLinkClickEvent`, `TCWSHelpResolveImageEvent`, ...), `TCWSHelpTreeOptions`, zoom limits and steps, `app:` link parameters |
| `CWS.Help.Core.Canvas` | `ICWSHelpCanvas`, `ICWSHelpImage`, `ICWSHelpImageProvider`, `TCWSHelpImageResolverProvider` |
| `CWS.Help.Core.Layout.Types` | Display-list records and `TCWSHelpLayoutData`, caching `TCWSHelpTextMeasurer` |
| `CWS.Help.Core.InlineLayout` | Line breaking, baseline alignment, preformatted (code) layout with styled spans |
| `CWS.Help.Core.Layout` | `TCWSHelpLayout`: block layout, painting, hit testing, anchors, selection and search |
| `CWS.Help.Core.Highlight` | Syntax highlighting: tokenizer registry `TCWSHelpHighlighters`, Pascal, SQL, JSON, XML/HTML, INI tokenizers |
| `CWS.Help.Core.Content` | Content sources: `TCWSHelpContentSource`, `TCWSHelpFolderSource`, `TCWSHelpZipSource`, `TCWSHelpResourceSource` |
| `CWS.Help.Core.Project` | `TCWSHelpProject` / `TCWSHelpTopic`: table of contents from `help.json`, lookups, navigation, document cache |
| `CWS.Help.Core.Check` | `TCWSHelpProjectChecker`: missing files, duplicates, broken links, anchors and images, unused topics |
| `CWS.Help.Core.Pack` | `TCWSHelpPacker`: zips a content folder for the zip and resource sources |
| `CWS.Help.Core.Search` | `TCWSHelpSearchIndex`: full-text search with ranking, prefix matching, diacritics folding, snippets |
| `CWS.Help.Core.HelpSystem` | `TCWSHelpSystemViewer`: `System.HelpIntfs` viewer (F1, `HelpContext`, `HelpKeyword`) |
| `CWS.Help.Core.Texts` | `TCWSHelpTexts`: captions, prompts and message pages of the containers and the help window in English and Polish |

```
 ContentSource (folder | zip | resource)
      │  ReadText / OpenStream
      ▼
 TCWSHelpProject (help.json -> topic tree) ──► TCWSHelpSearchIndex (lazy, full text)
      │  GetDocument(Topic)                 ◄── TCWSHelpSystemViewer (HelpContext / keyword / topic#anchor)
      ▼
 TCWSHelpDocument ─► TCWSHelpLayout ─► ICWSHelpCanvas
```

Coordinates are logical pixels (1/96 inch) stored as `Single`. Font sizes are points. Each adapter
maps logical pixels to device pixels (`ICWSHelpCanvas.Scale`).

### Using the engine (adapter view)

```pascal
Doc := TCWSHelpMarkdownParser.ParseText(MarkdownText);   // caller owns Doc
Layout := TCWSHelpLayout.Create;
Layout.ImageProvider := MyImageProvider;                  // optional
Layout.Build(Doc, StyleSheet, Canvas, ClientWidth);        // Relayout(NewWidth) on resize
// paint: canvas coordinates = document coordinates + offset
Layout.Paint(Canvas, RectF(ScrollX, ScrollY, ScrollX + W, ScrollY + H), PointF(-ScrollX, -ScrollY));
Hit := Layout.HitTest(DocPoint);       // hhkLink -> Hit.Link.Kind / Topic / Anchor / Action ...
if Layout.GetAnchorY('install', Y) then ScrollTo(Y);
Layout.SetSelection(Layout.TextPosAtPoint(P1), Layout.TextPosAtPoint(P2));
Clipboard := Layout.SelectedText;
Layout.Highlights := Layout.FindText('database', [hfoWholeWord]);
```

The layout does not paint the page background. Adapters fill it with
`StyleSheet.Body.BackColor`.

## Markdown dialect

The dialect follows CommonMark and GFM in a pragmatic way. It is close to the spec but not
100% conformant.

* ATX (`# H1` … `###### H6`) and setext (`===` / `---`) headings
* Paragraphs. Hard breaks come from two trailing spaces, a trailing `\` or `<br>`.
* `*em*`, `_em_`, `**strong**`, `__strong__`, `~~strike~~`, `` `code` ``, backslash escapes, and
  entities (`&amp;`, `&copy;`, `&#65;`, `&#x42;` …)
* Fenced code (```` ``` ```` and `~~~`, with an info string) and indented code
* Block quotes (nested, with lazy continuation)
* Ordered and bullet lists, nested, tight or loose, and GFM task items `- [ ]` / `- [x]`
* Thematic breaks (`---`, `***`, `___`)
* Inline links and images with titles, reference links (`[x][ref]`, `[ref][]`, `[ref]`) and
  definitions
* Autolinks `<https://…>` and `<mail@host>`, plus bare `http(s)://` URLs
* GFM tables with column alignment (`:--`, `:-:`, `--:`) and escaped `\|`
* Other inline HTML is shown as literal text.

### Extensions

```markdown
## Installation {#install}          explicit heading id
## Installation                     automatic id: "installation-1" (unique per document)

> [!NOTE]                           callouts: NOTE, TIP, IMPORTANT, WARNING, CAUTION
> Text of the note.

> [!WARNING] Custom title           optional title after the marker
> Body text.

![Main window](img/main.png){width=480}           image size (px); one value keeps the aspect ratio
![Icon](img/icon.png){width=16 height=16}
```

Link targets are classified by `TCWSHelpLinkTarget.Parse`:

| URL | Kind | Fields |
|---|---|---|
| `topic:install#requirements` (also `topic://…`) | `hlkInternalTopic` | `Topic`, `Anchor` |
| `#requirements` | `hlkAnchor` | `Anchor` |
| `http://…`, `https://…`, `mailto:…` | `hlkExternal` | `Url` |
| `app:options?page=general` (also `app://…`) | `hlkApp` | `Action`, `Params` |
| anything else (relative paths, other schemes) | `hlkOther` | `Url` |

See `Samples/Content/example.md` for a document that uses every feature.

## Styling

`TCWSHelpStyleSheet` holds one `TCWSHelpElementStyle` for each element:

* Body, H1 to H6, Paragraph
* Link, LinkHover, InlineCode, CodeBlock, BlockQuote
* CalloutNote, CalloutTip, CalloutImportant, CalloutWarning, CalloutCaution
* Table, TableHeader, TableCell, ListMarker, Image, ThematicBreak
* Selection, SearchHighlight
* CodeKeyword, CodeIdentifier, CodeString, CodeNumber, CodeComment, CodeOperator,
  CodeDirective, CodeTag, CodeAttribute, CodeType (syntax highlighting tokens,
  `TokenStyle(Kind)`)

It also has `ListIndent` and `ListItemSpacing`.

Each style can set these properties:

* font family, size, size scale and styles
* colour and background colour
* border colour, width and sides
* corner radius
* margin and padding
* line height

An empty or zero value, or a transparent colour, means "inherit". The style sheet comes with
the presets `hspLight` and `hspDark`. You can save it as JSON with `SaveToJSON` and load it with
`LoadFromJSON`. A partial JSON document changes only the keys it contains.

```json
{ "H1": { "FontSize": 24, "Color": "#FF0B5394" }, "CalloutTip": { "BackColor": "#FFE8F5E9" },
  "CodeKeyword": { "Color": "#FF0000FF", "FontStyles": ["Bold"] } }
```

## Content sources

`CWS.Help.Core.Content` abstracts where the topic files and images come from. Paths are relative,
use `/` (a `\` is accepted too), `.` and `..` are resolved and can never leave the root, and every
lookup is case-insensitive (also on case-sensitive file systems).

| Class | Content |
|---|---|
| `TCWSHelpFolderSource.Create(Dir)` | a directory on disk (including sub folders) |
| `TCWSHelpZipSource.Create(FileName [, InMemory])` / `.Create(Stream, OwnsStream)` | a zip archive (`System.Zip`). `InMemory = True` reads the file at once and leaves it unlocked |
| `TCWSHelpResourceSource.Create('HELP' [, HInstance])` | a zip linked into the executable as `RCDATA` |

```pascal
Text := Source.ReadText('install.md');            // UTF-8 (BOM respected)
Stream := Source.OpenStream('img/logo.png');      // caller frees; TryOpenStream returns False if missing
Files := Source.ListFiles('.md');                  // sorted relative paths
Path := TCWSHelpContentSource.ResolvePath('guide/setup.md', '../img/a.png');   // 'img/a.png'
```

To embed a help pack: create `HelpPack.zip` (`build.bat core` builds `Samples\HelpPack.zip` from
`Samples\Content`), add `HELP RCDATA "HelpPack.zip"` to a `.rc` file, link it with `{$R}` and open
it with `TCWSHelpResourceSource.Create('HELP')`.

## Help project (`help.json`)

`TCWSHelpProject` reads `help.json` (or `toc.json`) from the root of a content source and builds
the table of contents. Without a project file all `*.md` files form a flat list (`index.md` or
`README.md` first; title = first H1, else the file name; id = path without `.md`).

```json
{
  "title": "My Application Manual",
  "home": "index",
  "topics": [
    { "id": "index", "file": "index.md", "title": "Welcome",
      "contexts": [100], "keywords": ["intro", "start"],
      "children": [
        { "id": "install", "contexts": [200, 201], "keywords": ["setup"] },
        { "file": "guide/options.md" }
      ] },
    { "id": "reference", "title": "Reference",
      "children": [ { "id": "api", "file": "reference/api.md" } ] }
  ]
}
```

| Key | Meaning |
|---|---|
| `title` | Project title (default: title of the home topic) |
| `home` | Id of the start page (default: first topic with content) |
| `topics[].id` | Unique id used by `topic:id` links, `ShowTopicHelp` and the API (case-insensitive). Default: `file` without `.md` |
| `topics[].file` | Markdown file. Default: `<id>.md` if it exists; otherwise the topic is a grouping node without content |
| `topics[].title` | Text in the TOC. Default: first H1 of the file, else the id |
| `topics[].contexts` | Help context numbers (integers or numeric strings) for F1 / `HelpContext` |
| `topics[].keywords` | Index keywords for `HelpKeyword` / the keyword index (case-insensitive) |
| `topics[].children` | Nested topics |

```pascal
Project := TCWSHelpProject.CreateFromPath('C:\Help\MyApp.zip');   // or a folder; loads it
Topic := Project.FindTopic('install');            // also 'install.md', 'topic:install#steps'
Topic := Project.FindByContext(200);
Topics := Project.FindByKeyword('setup');
Project.ResolveTopicRef('install#steps', Topic, Anchor);
Doc := Project.GetDocument(Topic);                 // cached, owned by the project
Next := Project.NextTopic(Topic);                  // reading order, skips grouping nodes
Crumbs := Project.Breadcrumbs(Topic);
Stream := Project.OpenResource(Topic, 'img/shot.png');   // image src relative to the topic file
```

Documents returned by `GetDocument` belong to the project. With `CacheSize = 0` (default) they live
until `ClearCache`, `Load` or `Free`; with `CacheSize > 0` the least recently used ones are freed.
`ParseTopic` returns a document owned by the caller.

### Saving, checking and packing

`InsertTopic`, `MoveTopic` and `DeleteTopic` change the table of contents (topic files are not
touched). `SaveToJSON` / `SaveToFile` write it back as `help.json`; unknown properties are kept,
titles taken from an H1 are written explicitly, and the old file survives a failed save.
`TCWSHelpProjectChecker.Check(Project)` returns errors and warnings (missing files, duplicate ids,
contexts and files, broken links, anchors and images, unused `*.md` files), and
`TCWSHelpPacker.PackFolder(Folder, ZipFile)` builds the archive, leaving out `.*`, `__history`,
`__recovery`, `*.bak` and `*.tmp`.

## Full-text search

```pascal
Index := TCWSHelpSearchIndex.Create(Project);     // built lazily on the first Search
Results := Index.Search('instal datab');          // AND; the last word also matches as a prefix
for R in Results do
  // R.Topic, R.Score, R.Anchor (nearest heading id), R.Heading, R.Snippet, R.Matches[] (ranges in Snippet)
```

* Words are runs of Unicode letters, digits and `_`. Matching ignores case and diacritics
  (`CWSHelpFoldText`: Latin-1 and Latin Extended-A, so `zolw` finds `żółw`, `Lodz` finds `Łódź`).
* Weights: topic title 10, H1 5, H2 3, H3–H6 2, body 1; score = Σ ln(1 + weight) · idf;
  prefix-only matches count 70 %. Code blocks are indexed as body text.
* The index rebuilds itself when the project is reloaded (`Project.Generation`); call
  `Invalidate` when topic files changed without a reload.

## F1 and the help system

`TCWSHelpSystemViewer` (unit `CWS.Help.Core.HelpSystem`) is a `System.HelpIntfs` viewer
(`ICustomHelpViewer`, `IExtendedHelpViewer`, `IExtendedHelpViewer2`):

| Request | Mapped to |
|---|---|
| `ShowContextHelp(Ctx)` / `Application.HelpContext` / F1 on a control with `HelpContext` | topic whose `contexts` contain `Ctx` |
| `ShowHelp(Keyword)` / `Application.HelpKeyword` | topics with the keyword (`OnSelectTopic` chooses), else a topic reference |
| `ShowTopicHelp(Ref)` / `Application.HelpJump` | `id`, `id#anchor`, `topic:id#anchor` |
| `ShowTableOfContents` | `OnShowTableOfContents` (default: home topic) |
| `ShowSearch` / `ShowIndex` (`IHelpSystem3`) | `OnShowSearch` / `OnShowIndex` |
| any of the first four when the project has no topic with content | `OnShowNoTopics`, if assigned (the managers show a page about it); else nothing is found |

```pascal
CWSHelpRegisterViewer(Project,
  procedure(ATopic: TCWSHelpTopic; const AAnchor: string)
  begin
    HelpForm.ShowTopic(ATopic, AAnchor);
  end);
...
CWSHelpUnregisterViewer;      // optional: also done in the unit's finalization
```

VCL routes `Application.HelpContext`, `HelpKeyword`, `HelpJump` and F1 through `System.HelpIntfs`
automatically. FMX has no help-system support, so the FMX layer calls `CWSHelpShowContext`,
`CWSHelpShowKeyword`, `CWSHelpShowTopic` or `CWSHelpShowTableOfContents` (they return False
instead of raising). The project is not owned by the viewer: unregister (or set `Project := nil`)
before freeing it.

## Syntax highlighting

Fenced code blocks are coloured when the first word of the info string names a registered
language (`TCWSHelpLayout.HighlightCode`, default True). `{.pascal}` and `language-pascal` work too.

| Tokenizer | Aliases |
|---|---|
| `TCWSHelpPascalTokenizer` | pascal, delphi, pas, objectpascal, dpr, freepascal, fpc |
| `TCWSHelpSqlTokenizer` | sql, mysql, tsql, pgsql, postgresql, postgres, sqlite, plsql, firebird, interbase |
| `TCWSHelpJsonTokenizer` | json, jsonc, json5 |
| `TCWSHelpXmlTokenizer` | xml, html, htm, xhtml, svg, xaml, xsd, xsl, xslt, plist, dproj, groupproj |
| `TCWSHelpIniTokenizer` | ini, cfg, conf, properties, toml, reg |

Other languages are shown without colours. Token kinds (`TCWSHelpTokenKind`): Keyword,
Identifier, String, Number, Comment, Operator, Directive, Tag, Attribute, Type. Each kind has a
style (`CodeKeyword` … `CodeType`) whose colour, background and font styles are applied on top of
the `CodeBlock` font; both presets use palettes with at least 4.5:1 contrast. Add a language by
deriving from `TCWSHelpCodeTokenizer` (override `Scan`, call `AddToken`) and calling
`TCWSHelpHighlighters.RegisterTokenizer(['mylang'], TMyTokenizer)`.

## Quick start

The VCL and FMX layers use the same class names (`TCWSHelpViewer`, `TCWSHelpContainer`,
`TCWSHelpManager`, `TCWSHelpForm`) in different units, so do not use both layers in one unit.
The public API is the same too: apart from the `uses` clause and the few members listed in
[Differences between VCL and FMX](#differences-between-vcl-and-fmx), the same code works with both.
Event handlers need the types from `CWS.Help.Core.Viewer` and `CWS.Help.Core.Document` (the
design-time packages add these units to the form unit).
Add the unit folders `Source\Core` and `Source\Vcl` (or `Source\Fmx`) to the search path, or
install the packages (see [Building](#building)).

### VCL

Units: `CWS.Help.Vcl.Viewer`, `CWS.Help.Vcl.Container`, `CWS.Help.Vcl.HelpForm`
(`CWS.Help.Vcl.Canvas` for `TCWSHelpRenderMode`).

**F1 help window.** Drop a `TCWSHelpManager` on the main form (palette page "CWS Help"), then:

1. set `ContentPath` (a folder or a `.zip` with `help.json` / `*.md` files) or `ResourceName`
   (an `RCDATA` zip, see [Packaging help](#packaging-help)); `ResourceName` wins over `ContentPath`,
2. set `Active := True`,
3. set `HelpContext` (or `HelpKeyword`) on forms and controls. The numbers come from the
   `contexts` of the topics in `help.json`,
4. press F1. The shared `TCWSHelpForm` opens at the matching topic.

The manager stays inactive in the designer, also with `Active = True`.

```pascal
uses CWS.Help.Core.Style, CWS.Help.Vcl.HelpForm;

procedure TMainForm.FormCreate(Sender: TObject);
begin
  HelpManager.ContentPath := ExtractFilePath(ParamStr(0)) + 'Help';   // or ResourceName := 'HELPPACK'
  HelpManager.StylePreset := hspLight;                                 // hspLight | hspDark
  // HelpManager.FollowVclStyle := True;                               // VCL only: colours of the active VCL style
  HelpManager.Active := True;
  EditName.HelpContext := 200;
end;

HelpManager.ShowHelp;                     // home topic
HelpManager.ShowTopic('install#steps');  // id, id#anchor, topic:id#anchor or a keyword
HelpManager.ShowContext(200);
HelpManager.ShowSearch('database');
```

**Embedded help.** Put a `TCWSHelpContainer` on a form (toolbar, contents tree, full-text search
and the viewer) and choose the content with the `...` button of `ContentPath`. The designer shows it at
once, see [Preview in the designer](#design-preview). The same in code:

```pascal
uses CWS.Help.Vcl.Container;

Help := TCWSHelpContainer.Create(Self);
Help.Parent := Self;
Help.Align := alClient;
Help.ContentPath := 'C:\Help\MyApp.zip';       // or ResourceName := 'HELPPACK'
Help.OnAppLink := HelpAppLink;                 // app:action?name=value links
Help.GoTopic('install', 'requirements');
Help.Viewer.Zoom := 120;                       // the inner viewer is published
```

**Viewer only.** `TCWSHelpViewer` shows a single Markdown document (no project, no navigation). Put it on
a form and choose the file with the `...` button of `FileName`, or type Markdown into `Lines`.
`BaseDirectory` alone shows nothing: it is only the folder of the images. In code:

```pascal
uses CWS.Help.Vcl.Viewer;

Viewer.FileName := 'C:\Help\index.md';  // images are searched in C:\Help; or Viewer.Markdown := '# Title',
                                        // or Viewer.Lines.Text := ...
Viewer.StyleSheet.LoadPreset(hspDark);
if Viewer.FindText('license') > 0 then Viewer.FindNext;
```

### FMX

Units: `CWS.Help.Fmx.Viewer`, `CWS.Help.Fmx.Container`, `CWS.Help.Fmx.HelpForm`.

**F1 help window.** Same steps as in VCL with a `TCWSHelpManager` from `CWS.Help.Fmx.HelpForm`.
FMX has no F1 routing of its own, so the manager chains its handler into the `OnKeyDown` of every
form while `Active` is True (`HandleF1` switches it off).

```pascal
uses CWS.Help.Core.Style, CWS.Help.Fmx.HelpForm;

HelpManager.ContentPath := TPath.Combine(TPath.GetDirectoryName(ParamStr(0)), 'HelpPack.zip');
HelpManager.StylePreset := hspLight;     // hspLight | hspDark
HelpManager.Active := True;
EditName.HelpContext := 200;             // F1 walks up the parents to the first HelpContext/HelpKeyword

HelpManager.ShowHelp;
HelpManager.ShowTopic('install#steps');
HelpManager.ShowContext(200);
HelpManager.ShowSearch('database');
HelpManager.ShowHelpFor(Button1);        // what F1 does for a control
```

**Embedded help.**

```pascal
uses CWS.Help.Fmx.Container;

Help := TCWSHelpContainer.Create(Self);
Help.Parent := Self;
Help.Align := TAlignLayout.Client;
Help.ContentPath := 'C:\Help\MyApp.zip';       // or ResourceName := 'HELPPACK'
Help.ChromeTheme := cctAuto;                    // cctAuto | cctLight | cctDark
Help.GoTopic('install', 'requirements');
Help.Viewer.StyleSheet.LoadPreset(hspDark);     // chrome follows the style sheet (cctAuto)
```

**Viewer only.**

```pascal
uses CWS.Help.Fmx.Viewer;

Viewer.FileName := 'C:\Help\index.md';          // or Viewer.Markdown := '# Title', or Viewer.Lines.Text := ...
Viewer.FindText('license');
```

### Preview in the designer {#design-preview}

Both design packages show the real content on the form, in VCL and in FMX:

* `TCWSHelpViewer` shows the file of `FileName`, or `Lines`.
* `TCWSHelpContainer` shows the contents tree and the home topic of `ContentPath`. Links, buttons and the
  search do nothing there. A `ResourceName` cannot be read in the IDE, because the resource is linked into the
  application; a note says so.
* A control without content shows a hint about what to set. The hint exists in the designer only.
* A missing or damaged file or folder gives a short message in the control. The form still opens.

The form file contains only the paths, never the loaded text. Files are read once and not kept open, so
another program can change or delete them. After such a change choose **Reload help** from the context menu
of the control.

`FileName`, `BaseDirectory` and `ContentPath` (also the one of the manager) have a `...` button. The buttons
store full paths. A relative path can be typed: the designer resolves it against the folder of the **active
project**, the program against its current directory. For files next to the program set the path in code:
`ExtractFilePath(ParamStr(0)) + 'Help'`.

### Using your own project object

A `TCWSHelpProject` can be shared by the manager, the container and your code. Such an
**external** project is not owned by the controls: set `Project := nil` on every container
and manager (or free them) **before** freeing the project.

```pascal
Project := TCWSHelpProject.CreateFromPath('C:\Help\MyApp.zip');
HelpManager.Project := Project;      // F1 window
Help.Project := Project;             // embedded container
...
Help.Project := nil;  HelpManager.Active := False;  HelpManager.Project := nil;
Project.Free;
```

## VCL components

Palette page **CWS Help**: `TCWSHelpViewer`, `TCWSHelpContainer`, `TCWSHelpManager`
(`TCWSHelpForm` is created at run time).

### TCWSHelpViewer (`CWS.Help.Vcl.Viewer`, `TCustomControl`)

Paints through Direct2D/DirectWrite with an automatic fallback to GDI. It has native scroll bars,
smooth wheel scrolling, keyboard navigation, selection, copy, zoom and search.

| Member | Notes |
|---|---|
| `FileName` | Markdown file to show, loaded when it is set and when the form is loaded, see [below](#viewer-filename) |
| `Lines: TStrings` | Markdown source (published, stored in the form unless it comes from `FileName`) |
| `Markdown: string` | same text as one string (public) |
| `StyleSheet: TCWSHelpStyleSheet` | element styles; `StyleSheet.LoadPreset(hspLight / hspDark)` |
| `BaseDirectory` | folder for relative image paths; empty = folder of the loaded file. It shows no content by itself |
| `RenderMode` (`hrmAuto`, `hrmDirect2D`, `hrmGDI`) | VCL only; `IsUsingGdi` tells what is in use |
| `FollowVclStyle` | derives body colours and the light/dark preset from the active VCL style |
| `Zoom` | 25..500 %, default 100; `ZoomIn`, `ZoomOut`, `ZoomReset` |
| `WrapCodeBlocks`, `HighlightCode`, `SmoothScrolling`, `BorderStyle` | |
| Events | `OnLinkClick(Target, var Handled)`, `OnTopicLink(Topic, Anchor)`, `OnAppLink(Action, Params)`, `OnResolveImage(Source, var FileName, var Stream)` (the viewer frees the stream), `OnDocumentChange` |
| Loading | `Reload` (reads `FileName` again), `LoadFromFile`, `LoadFromStream`, `Clear`, `LoadDocument(Doc, Project, Topic)` (not owned), `ShowTopic(Project, Topic, Anchor)`, `DetachProject(Project)` |
| Navigation | `ScrollToAnchor`, `ScrollToTop`, `ScrollTo(X, Y)`, `ScrollBy(DX, DY)`, `ScrollX`, `ScrollY`: logical pixels, independent of the zoom |
| Search | `FindText(Text, Options)` returns the match count, `FindTextFromAnchor`, `FindNext`, `FindPrevious`, `ClearFind`, `MatchCount`, `CurrentMatch` |
| Other | `SelectAll`, `ClearSelection`, `CopyToClipboard`, `SelectedText`, `InvalidateLayout`, `Document`, `Project`, `Topic`, `ContentWidth`, `ContentHeight` |
| `ShowMessagePage(Title, Text)` | shows a message instead of the content without changing `Lines`; two empty strings remove it |
| `DesignHint` | text of an empty viewer in the designer (public) |
| `ScrollBarsClass` | own scroll bars painted over the content (`CWS.Help.Vcl.Skin`); nil = native ones (public, not published) |

#### FileName, Lines and BaseDirectory {#viewer-filename}

* While `FileName` is set, the text comes from that file. `Lines` and `Markdown` return it, but it is not
  stored in the form. When a form file contains both, the file wins.
* Any other content empties `FileName`: a change of `Lines` or `Markdown`, `LoadFromFile`, `LoadFromStream`,
  `Clear`, `LoadDocument` and `ShowTopic`. So editing `Lines` of a loaded file in the Object Inspector turns
  the text into text of the form; set `BaseDirectory` then if it has relative images.
* `FileName := ''` empties the viewer if it showed a file.
* Images are searched in `BaseDirectory` if it is set, else in the folder of the file.
* A missing or unreadable file raises no exception, neither in the designer nor at run time: the viewer shows a
  message, `Lines` is empty and `FileName` keeps its value. This is how the container treats a wrong
  `ContentPath`. `LoadFromFile` does raise an exception.
* A relative path is relative to the current directory at run time and to the project folder in the designer.

### TCWSHelpContainer (`CWS.Help.Vcl.Container`, `TCustomPanel`)

Toolbar (back, forward, home, previous/next topic, breadcrumbs, in-topic find with Ctrl+F / F3),
left panel with the **Contents** tree and the **Search** tab, and the viewer. History keeps topic,
anchor and scroll position.

| Member | Notes |
|---|---|
| `ContentPath` (alias `ContentFolder`), `ResourceName`, `Project` | content; the first one set wins: `Project` (external), `ResourceName`, `ContentPath` |
| `HomeTopic`, `ShowOutline`, `ShowToolbar`, `OutlineWidth` | |
| `TreeOptions` | functions and sizes of the contents tree, see [Contents tree options](#contents-tree-options) |
| `Texts` | language and wording of captions, prompts and messages, see [Texts and languages](#texts-and-languages) |
| `Viewer` | the inner `TCWSHelpViewer` (published sub-component) |
| `OwnsProject` | True when the container created the project and frees it |
| `GoTopic(Ref or Topic, Anchor)`, `GoHome`, `GoBack`, `GoForward`, `GoPreviousTopic`, `GoNextTopic`, `GoContext(Ctx)`, `GoKeyword(Kw)` | return False when the target does not exist |
| `CurrentTopic` (id), `Topic` | the topic that is shown |
| `CanGoBack`, `CanGoForward`, `ClearHistory` | |
| `FocusSearch`, `ShowSearchTab(Text)`, `ShowContentsTab`, `OpenSearchResult(Index)`, `SearchResultCount` | |
| `Reload`, `RefreshProject` | load the content again; update the view after changing an external project. Content that cannot be loaded gives a message in the viewer, not an exception |
| Events | `OnLinkClick`, `OnTopicLink(Topic, Anchor, var Handled)` (before the container navigates), `OnAppLink`, `OnResolveImage`, `OnTopicChange(Sender, Topic)` |
| `ChromePainterClass`, `ChromePalette`, `ChromePainter`, `ScrollBarsClass` | another look of the toolbar, tabs, edits, tree and results (`CWS.Help.Vcl.Skin`); nil = native look, which does not use `ChromePalette` (public, not published) |

#### Contents tree options

`TreeOptions` (`TCWSHelpTreeOptions` in `CWS.Help.Core.Viewer`) is the same in VCL and FMX, in the
container and in the manager, which hands it to the help window. Changes take effect at once and keep the
selection, the scroll position and, where possible, the open nodes. Use `BeginUpdate` / `EndUpdate`
around several changes.

| Property | Default | Notes |
|---|---|---|
| `ShowHeadings` | True | headings of the current topic as a flat list below it; a click scrolls to the heading without a history entry |
| `HeadingMinLevel`, `HeadingMaxLevel` | 2, 3 | levels shown (1..6); setting one moves the other along when needed. A level 1 heading at the start of the topic is its title and is left out |
| `ExpandOnLoad` | True | whole tree open after loading; False = only the path to the current topic. A change at run time opens or closes the tree |
| `ExpandCurrent` | True | open the node of the current topic; False = the headings stay behind its expand button |
| `ShowExpandButtons` | True | False = no buttons, the whole tree is open and nothing collapses by mouse, keyboard or code |
| `ExpandGroupOnClick` | True | a click on a group without content opens or closes it |
| `SyncSelection` | True | the tree follows links, back / forward and search; False = only clicks and keys in the tree select (the first topic after loading is still selected) |
| `HotTrack` | True | highlight under the pointer; only with a skin, the native looks have none |
| `ShowHints` | True | hint with the whole text of a row that is cut off |
| `Indent`, `RowHeight` | 0 | logical pixels (at most 200), scaled with the DPI; 0 = size of the look |

```pascal
Help.TreeOptions.HeadingMaxLevel := 2;
Help.TreeOptions.ShowExpandButtons := False;
```

#### Texts and languages

`Texts` (`TCWSHelpTexts` in `CWS.Help.Core.Texts`) is the same in VCL and FMX, in the container and in the
manager, which hands it to the help window. Changes take effect at once and keep the topic, the search and
the scroll positions. Use `BeginUpdate` / `EndUpdate` around several changes.

| Property | Text |
|---|---|
| `Language` | `hlgEnglish` (default), `hlgPolish`, `hlgSystem` (Polish on a system with a Polish user interface, else English) |
| `WindowCaption` | caption of the help window when neither `FormCaption` nor the project has one |
| `Contents`, `Search` | tabs of the left panel |
| `FindInTopic`, `SearchAllTopics` | prompts of the edits |
| `Back`, `Forward`, `Home`, `PreviousTopic`, `NextTopic`, `FindNext`, `FindPrevious` | toolbar: captions or hints. The keys in brackets are added to the hints |
| `PreviousButton`, `NextButton` | short captions beside the arrows, native look of FMX only |
| `Undo`, `Cut`, `Copy`, `Paste`, `Delete`, `SelectAll` | context menu of the edits, see [below](#context-menu-of-the-edits) |
| `NoMatches`, `NoResults` | nothing found in the topic, in all topics |
| `ResultCount` | number of results: the forms separated by `\|`, `%d` is the number. One form for all numbers, two (`%d result\|%d results`) for 1 and the others, three for 1, for 2 to 4, 22 to 24 and so on, and for the others, as in Polish |
| `NotFoundTitle`, `NotFoundText`, `LoadErrorTitle`, `NoTopicsTitle`, `NoTopicsText`, `TopicNotFoundTitle`, `TopicNotFoundText`, `TopicEmptyText`, `NoContentTitle`, `NoContentText`, `ResourceTitle`, `ResourceText` | message pages in place of a topic; the texts are Markdown and `%s` is the path, the topic or the resource |

A text that is assigned replaces the one of the language, also after a change of `Language`; `''` brings the
text of the language back. Only own texts are stored in the form file. For another language set all of them.
`BackHint`, `ForwardHint`, `ResultCountText(Count)` and `GetPage` give the composed texts.

```pascal
HelpManager.Texts.Language := hlgPolish;          // uses CWS.Help.Core.Texts
HelpManager.Texts.WindowCaption := 'Podręcznik';
```

Not included: messages of exceptions (also on the page *Help content cannot be loaded*) and titles of callouts
(`> [!NOTE] Uwaga` sets one in the topic).

#### Context menu of the edits

The two edits of the container (*Find in topic* and *Search all topics*) have a context menu in the language of
`Texts` and in the colours of the help, read each time it opens. There is nothing to switch on. A `PopupMenu`
that the application assigns to an edit is never replaced.

| Look | Menu |
|---|---|
| VCL | dark when the style sheet of the viewer is dark (`hspDark`, for example), else the light menu of Windows; with a `ChromePainterClass` in the colours of `ChromePalette` |
| VCL style | painted by the style, or in its colours when `TStyleManager.SystemHooks` has no `shMenus` |
| Fluent look | `TCWSPopupMenu` of the CWStudio library |
| FMX | painted by the container in the colours of `ChromePalette` |
| WinUI look | `TCWSHelpEditMenu`, see [WinUI look](#winui-3-look-cwshelpfmxwinui) |

A painter can supply another menu: override `CreateEditMenu` of `TCWSHelpChromePainter`.

### TCWSHelpManager and TCWSHelpForm (`CWS.Help.Vcl.HelpForm`)

`TCWSHelpManager` (non-visual) loads the project and registers it with `System.HelpIntfs`.
`Application.HelpContext`, `HelpKeyword`, `HelpJump` and F1 on controls are routed by the VCL
itself (`TCustomForm` handles `WM_HELP` and calls `Application.HelpContext`), so no key hooking
is needed. `TCWSHelpForm` is the non-modal window (singleton, bounds are remembered in memory)
hosting a `TCWSHelpContainer` (`TCWSHelpForm.Instance.Container`).

| Member | Notes |
|---|---|
| `ContentPath`, `ResourceName`, `Project` | `ResourceName` takes precedence over `ContentPath`; `Project` is external |
| `FormCaption` | caption of the help window (default: title of the project, else `Texts.WindowCaption`) |
| `HomeTopic` | topic shown by `ShowHelp` (default: home topic of the project) |
| `TreeOptions` | [contents tree](#contents-tree-options) of the help window |
| `Texts` | [language and wording](#texts-and-languages) of the help window |
| `StylePreset: TCWSHelpStylePreset` | `hspLight`, `hspDark` |
| `FollowVclStyle` | VCL only: use the colours of the active VCL style; overrides `StylePreset` |
| `Active` | loads the project and registers the viewer; `Project` is nil while inactive |
| `ShowHelp`, `ShowTopic(Ref)`, `ShowContext(Ctx)`, `ShowSearch(Text)`, `ShowHelpFor(Control)` | return False when nothing was shown (inactive, no content, unknown topic); `ShowHelpFor` walks up the parent chain to the first `HelpContext` / `HelpKeyword`, else calls `ShowHelp` |
| `HideHelp` | |
| Missing content | a `ContentPath` that does not exist, or content without topics, raises no exception: the help window shows a page that says so (with the path) for every `ShowXxx` method and for F1. `ShowHelp` returns True, `ShowTopic`, `ShowContext` and `ShowSearch` return False. A damaged zip or `help.json` and a missing resource raise an exception when `Active` becomes True |
| `OnApplyStyle(Sender, Form)` | after `StylePreset` or the VCL style was loaded into the help window: apply own colours to `Form.Container` (public, not published) |
| `FormClass` | class of the help window, a descendant of `TCWSHelpForm` that overrides `Create` (public, not published). A shared window of another class is freed and created again, so do not change it in an event of that window |

### Fluent look (`CWS.Help.Vcl.Fluent`)

Optional: gives the VCL controls the WinUI 3 / Fluent look in the colours of the **CWStudio
Components Library** (VCL; a separate product, units `CWSFluentColors` and `CWSFluentColorsMulti`).
Only the units in `Source\Vcl\Fluent` and the package `CWSHelpVclFluent` need the library.

```pascal
uses CWS.Help.Vcl.Fluent;

TCWSHelpFluentSkin.Attach(HelpContainer);  // embedded help
TCWSHelpFluentSkin.Attach(HelpViewer);     // a viewer without container
TCWSHelpFluentSkin.Attach(HelpManager);    // the F1 window
```

`Attach` returns the skin, which is owned by the control and freed with it; a second call returns
the same one. Without a skin nothing changes, and freeing the skin brings the native look back.

* **Viewer**: the text sizes, spacing and callouts of the FMX WinUI look, and thin scroll bars over
  the content that expand under the pointer (`ScrollBarsClass`).
* **Container**: icon buttons, text boxes with an accent line when focused, tabs with an accent
  pill, rounded rows in the contents tree (topics and headings) and the search results
  (`ChromePainterClass`). They are still the native edits, tree and list, so keyboard, input
  methods and focus work as before; only the painting is replaced.
* **F1 window**: `Attach` sets `FormClass` of the manager to `TCWSHelpFluentForm`. It keeps the
  native frame and gives the caption the colour of the toolbar (Windows 11; dark or light only on
  Windows 10). There is no Mica: the GDI controls below the caption are opaque, so it would show in
  the caption alone.

**Theme and accent changes** need no code. Apply the theme as for the other controls of the
library (`FluentApplyTheme`, `FluentSetDarkMode`, `FluentApplySystemTheme`); the help follows
within 250 ms. `TCWSHelpFluentSkin.Refresh` applies a change at once. The callbacks
`FluentOnThemeChange` and `FluentOnSystemThemeChange` are never used by the skin, they stay free for
the application: it registers a listener of its own with `CWSFluentColorsMulti` and compares the
variables it uses four times a second (one timer for all skins, only while there is one).

* The two colour units of the library are independent. The skin takes `CWSFluentColorsMulti` once a
  theme was applied to it, otherwise `CWSFluentColors`; if an application changes both, the one that
  changed last. `TCWSHelpFluentSkin.ColorSource` fixes the choice.
* The library has no accent setting. For an accent of your own assign `flCompoundBrandBackground`,
  `flCompoundBrandStroke`, `flBrandForegroundLink` and `flBrandForegroundLinkHover` after each
  `FluentApplyTheme`, which resets them.
* A theme change rewrites the **whole style sheet** and `ChromePalette`. Put your own changes in
  `OnThemeApplied` of the skin, which also fires when it is assigned.
* With a VCL style the skin wins: `Attach` switches `Viewer.FollowVclStyle` off (freeing the skin
  restores it), and `FollowVclStyle` and `StylePreset` of a skinned manager have no effect.

For the author line that applications must show see [License](#license).

## FMX components

Palette page **CWS Help**: `TCWSHelpViewer`, `TCWSHelpContainer`, `TCWSHelpManager`
(`TCWSHelpForm` is built in code, no `.fmx` file). Platform specific code (opening URLs) is isolated
in `CWS.Help.Fmx.Platform` (`CWSHelpOpenUrl`: Windows, macOS, Linux via `xdg-open`).

### TCWSHelpViewer (`CWS.Help.Fmx.Viewer`, `TControl`)

A control with two `TScrollBar` children. Zoom uses a canvas matrix. There is a single
renderer (no `RenderMode`). All members of the VCL viewer except `RenderMode`, `IsUsingGdi`,
`FollowVclStyle` and `BorderStyle` exist with the same names, parameters and units. FMX only:

| Member | Notes |
|---|---|
| `GetHeadings` | headings of the document (`TCWSHelpHeadingInfo` array) |
| `OnStyleSheetChanged` | after a change of the style sheet |
| `ScrollBarsClass` | own scroll bars that lie over the content, a descendant of `TCWSHelpScrollBars` (`CWS.Help.Fmx.Skin`); nil (default) = FMX scroll bars beside it |

### TCWSHelpContainer (`CWS.Help.Fmx.Container`, `TControl`)

Same layout as in VCL (toolbar, breadcrumbs, contents tree, search tab, splitter, viewer), but the
chrome is painted with its own palette and follows the viewer style sheet. All members of the VCL
container exist with the same names and behaviour. FMX only:

| Member | Notes |
|---|---|
| `ChromeTheme` (`cctAuto`, `cctLight`, `cctDark`, `cctCustom`) | `cctAuto` = dark when the style sheet background is dark; `cctCustom` = the assigned `ChromePalette` |
| `ChromePalette` | the colours in use; assigning them sets `cctCustom`. A transparent `Panel` shows the form behind |
| `ScrollBarsClass` | as in the viewer, for the viewer, the contents tree and the search results |
| `ChromePainterClass`, `ChromePainter` | another look of the toolbar buttons, tabs, edit frames and rows: a descendant of `TCWSHelpChromePainter` (`CWS.Help.Fmx.Skin`), created and owned by the container. It paints and gives sizes; mouse, keys and layout stay in the container. nil (default) = the built-in look |

**Your own navigation panel.** The left panel is optional: hide it with `ShowOutline = False` and put
your own control beside the container. `Project.Roots` and the children of each topic give the table of
contents, `GoTopic` opens a topic and `OnTopicChange` tells which one is open (links, back, search):

```pascal
// uses FMX.TreeView, CWS.Help.Core.Project;  ContentsTree: TTreeView beside Help
procedure TMainForm.FillTree(AParent: TFmxObject; ATopic: TCWSHelpTopic);
var
  LItem: TTreeViewItem;
  LIndex: Integer;
begin
  LItem := TTreeViewItem.Create(Self);
  LItem.Text := ATopic.Title;
  LItem.TagObject := ATopic;
  LItem.Parent := AParent;
  for LIndex := 0 to ATopic.ChildCount - 1 do
    FillTree(LItem, ATopic[LIndex]);
end;

procedure TMainForm.UseOwnPanel;  // after the content was loaded
var
  LIndex: Integer;
begin
  Help.ShowOutline := False;
  for LIndex := 0 to Help.Project.RootCount - 1 do
    FillTree(ContentsTree, Help.Project.Roots[LIndex]);
  ContentsTree.ExpandAll;
  ContentsTree.OnChange := ContentsTreeChange;
  Help.OnTopicChange := HelpTopicChange;
end;

procedure TMainForm.ContentsTreeChange(Sender: TObject);
begin
  if (ContentsTree.Selected <> nil) and (ContentsTree.Selected.TagObject <> Help.Topic) then
    Help.GoTopic(TCWSHelpTopic(ContentsTree.Selected.TagObject));
end;

procedure TMainForm.HelpTopicChange(Sender: TObject; const ATopic: string);
var
  LIndex: Integer;
begin
  for LIndex := 0 to ContentsTree.GlobalCount - 1 do
    if ContentsTree.ItemByGlobalIndex(LIndex).TagObject = Help.Topic then
      ContentsTree.Selected := ContentsTree.ItemByGlobalIndex(LIndex);
end;
```

`ShowSearchTab` (the full-text search) shows the built-in panel again. The items refer to topics of the
project, so fill the tree again after the content was reloaded.

### TCWSHelpManager and TCWSHelpForm (`CWS.Help.Fmx.HelpForm`)

All members of the VCL manager except `FollowVclStyle` exist with the same names and behaviour;
`Active` also hooks F1. FMX only:

| Member | Notes |
|---|---|
| `HandleF1` | open the help window on F1 (default True) |
| `HookForm(Form)`, `UnhookForm(Form)` | manual control of the F1 hook |
| `OnApplyStyle(Sender, Form)` | after `StylePreset` was loaded into the help window: apply own colours to `Form.Container` (public, not published) |
| `FormClass` | class of the help window, a descendant of `TCWSHelpForm` that overrides `CreateNew` (public, not published). A shared window of another class is freed and created again, so do not change it in an event of that window |

F1 mechanism: forms of `Screen` are hooked when the manager becomes active and when they are
shown or activated. The manager **chains** the form's previous `OnKeyDown` handler: that handler is
called first and, if it consumes F1 (`Key = 0`), the manager does nothing. A handler assigned
later is re-chained on activation, and removing the hook restores the previous one. Only plain F1
(no Ctrl/Alt/Shift) is handled.

### WinUI 3 look (`CWS.Help.Fmx.WinUI`)

Optional: gives the FMX controls the colours, the text sizes, the scroll bars and the control look of
the **CWStudio FMX Components Library** (a separate product, units `CWSFMX.WinUI.*`). Only the units
`CWS.Help.Fmx.WinUI*` and the package `CWSHelpFmxWinUI` need the library.

```pascal
uses CWS.Help.Fmx.WinUI;

TCWSHelpWinUISkin.Attach(HelpContainer);  // embedded help
TCWSHelpWinUISkin.Attach(HelpViewer);     // a viewer without container
TCWSHelpWinUISkin.Attach(HelpManager);    // the F1 window
```

`Attach` returns the skin, which is owned by the control and freed with it; a second call returns
the same one. The palette is that of the `TCWSFMXFormWinUI` around the control (for a manager:
of the form that owns it), on other forms the application accent and the Windows app mode. Changes
of theme and accent are followed at runtime; topic, position, selection, matches and zoom stay.
With an active backdrop (Mica) the toolbar and the left panel are transparent.

The edit fields of the container get the context menu of `CWS.Help.Fmx.WinUI.EditMenu` in the
colours of the theme. The menu of FMX is always light, so `TCWSHelpEditMenu.Attach(Self)` gives this one to
the other edit fields of your form too; a `PopupMenu` of the application is never replaced.

* **Container**: subtle icon buttons (the texts become hints), text boxes with an accent line when
  focused, tabs like a SelectorBar, and rounded rows with an accent pill in the contents tree and the
  search results. They are painted by `TCWSHelpWinUIChromePainter` (`ChromePainterClass`).
* **F1 window**: `Attach` sets `FormClass` of the manager to `TCWSHelpWinUIForm`
  (`CWS.Help.Fmx.WinUI.HelpForm`), a `TCWSHelpForm` with the title bar of the library and Mica
  (Windows 11 22H2; a solid colour on older systems, the native title bar on other platforms).
  Its `Backdrop` property selects another material. Attach the skin before the application changes
  `TCWSHelpForm.Instance`: a plain window that exists already is replaced.

A theme change rewrites the **whole style sheet** and `ChromePalette`. Put your own changes in
`OnThemeApplied`, which also fires when it is assigned:

```pascal
TCWSHelpWinUISkin.Attach(HelpContainer).OnThemeApplied := HelpThemeApplied;

procedure TMainForm.HelpThemeApplied(Sender: TObject);
begin
  TCWSHelpWinUISkin(Sender).Viewer.StyleSheet.H1.Color := TAlphaColors.Teal;
end;
```

The scroll bars lie over the content: a thin indicator while there is something to scroll,
expanded under the pointer. For the author line that applications must show see [License](#license).

### Differences between VCL and FMX

| Topic | VCL | FMX |
|---|---|---|
| Style following the application style (viewer, manager) | `FollowVclStyle` | n/a |
| Back end | `RenderMode`: Direct2D (DirectWrite) or GDI; `IsUsingGdi` | one FMX canvas |
| Viewer border | `BorderStyle` | n/a |
| Viewer extras | | `GetHeadings`, `OnStyleSheetChanged` |
| Container chrome | native VCL controls (`TTreeView`, `TPageControl`, ...); `ChromePalette` is used with a `ChromePainterClass` only | own painted chrome, `ChromeTheme`, `ChromePalette` |
| Skin classes (`CWS.Help.Vcl.Skin`, `CWS.Help.Fmx.Skin`) | scroll bars are an object that paints into the scrolled window; painter with `TCanvas`, device pixels and `PPI` | scroll bars are a control; painter with the FMX canvas and logical pixels |
| Optional look | `TCWSHelpFluentSkin` (CWStudio Components Library) | `TCWSHelpWinUISkin` (CWStudio FMX Components Library) |
| Constructor that a `FormClass` overrides | `Create` | `CreateNew` |
| Contents tree (`TreeOptions` is the same) | native look: headings in the normal text; an arrow key on a group opens or closes it like a click | native look: headings small and dim; an arrow key on a group only opens it |
| Container loads its content | when it has a parent | when `ContentPath`, `ResourceName` or `Project` is set |
| F1 | `System.HelpIntfs`: `WM_HELP` -> `Application.HelpContext` (handled by the VCL) | manager hooks the forms' `OnKeyDown` (chained); `HandleF1`, `HookForm`, `UnhookForm` |
| `ShowHelpFor` parameter | `TControl` | `TFmxObject` |
| Freeing the manager | the help window is hidden and freed when the program ends | the help window it used is freed too |
| Inherited members | `TCustomControl` / `TCustomPanel` (`Constraints`, `OnContextPopup`, ...) | `TControl` (`Margins`, `Opacity`, `Position`, ...); key and mouse events have the FMX signatures |
| Platforms | Windows | Windows, macOS (compiled); Linux (see limitations) |

## Help editor

`Tools\HelpEditor` is an FMX application (CWStudio FMX Components, WinUI 3 look) for writing help
projects: contents tree and topic properties on the left, Markdown text in the middle, live
`TCWSHelpViewer` preview on the right. It opens a folder or a `help.json` given
on the command line.

`Install.bat` builds it as `Tools\CWSHelpEditor.exe` and adds it to the menu of the IDE: **Tools > CWS Help
Editor**. You can also open `Tools\HelpEditor\CWSHelpEditor.dproj` in the IDE and build it there: the Release
configuration writes `Tools\CWSHelpEditor.exe`, Debug writes to `Tools\HelpEditor\<platform>\Debug`. The
exe needs no other files of the repository, so copy it wherever you like and, if you want, change the path
in **Tools > Configure Tools**.

For work on the editor there is `build.bat editor [32|64]`: it also runs `CWSHelpEditorTests` and writes
`build\Editor\<platform>\CWSHelpEditor.exe`. `CWSFMX_LIB` names the folder of the component library;
without the library only the tests are built.

* **New project** creates `help.json` and `index.md` in a folder; **Open** takes any folder with
  Markdown files (`toc.json` is kept, without a project file Save creates `help.json`). Zip files
  cannot be edited; **Export as zip** writes one for `TCWSHelpManager` / `ResourceName`.
* Nothing is written before **Save** (Ctrl+S), except new projects and copied images. Encoding and
  line ends of a file are kept. A file that another program changed is only overwritten after a question.
* Removing a topic takes it out of the contents; its file stays on disk.
* **Check** (F7) lists broken links and anchors, missing images and files, duplicate ids, unused files.
* **Find** (Ctrl+F) and **Replace** (Ctrl+H) work in this topic or in all topics; F3 and Shift+F3 go to
  the next and previous match, Escape closes the bar. In all topics Enter lists the matches in the pane
  below the text. Plain text only. **Replace all** in all topics asks first and names read-only files.
* When **Apply** changes the id or the file of a topic, the editor offers to update the links to it in
  all topics, and the relative links and images of a text that moves to another folder. A text whose
  links cannot be changed without changing anything else is left alone and named.
* Every topic keeps its own undo steps, selection and scroll position until the project is closed or its
  file is read again from disk. Replace and updated links can be undone topic by topic.

**Built-in help**: **Help > Help contents** (F1) opens the help of the editor, shown with the components of
this library in the theme of the editor; F1 opens the topic about what has the focus. **Help > English** and
**Help > Polski** choose the language (by default that of Windows) and the choice is remembered. The sources
are the two help projects `Tools\HelpEditor\Help\en` and `Help\pl`, with the same topic ids and anchors:
open them in the editor itself. `Tools\HelpEditor\MakeHelp.ps1` packs them into `CWSHelpEditor.Help.res`
(RCDATA `HELP_EN` and `HELP_PL`), which is in git and linked into the exe. Run it after a change of the help,
before a build in the IDE or with msbuild; `build.bat editor` runs it itself.

Switches: `-topic=id`, `-check`, `-settings=file`, `-light`, `-dark`, `-scale=percent`, `-autoclose=ms`.
Settings are in `%APPDATA%\CWSHelpEditor\settings.ini`.

## Packaging help

A help pack is a zip that contains `help.json`, the `.md` topics and the images, with the paths
relative to the zip root. `build.bat core` creates `Samples\HelpPack.zip` from `Samples\Content`
with PowerShell. Do the same for your own content:

```
powershell -NoProfile -Command "Compress-Archive -Path 'Help\*' -DestinationPath 'HelpPack.zip' -Force"
```

Use `Help\*` (the contents of the folder), not the folder itself, so `help.json` sits at the root.

To embed the pack in the executable, add a resource file, for example `HelpPack.rc`:

```
HELPPACK RCDATA "HelpPack.zip"
```

Compile it (`brcc32 HelpPack.rc`, or add the `.rc` file to the project in the IDE) and link it
with `{$R 'HelpPack.res'}` in the `.dpr`. Then set `ResourceName := 'HELPPACK'` on the manager
or the container (the name is `TCWSHelpResourceSource.Create('HELPPACK')` underneath). The
resource is searched in the main module (`HInstance`); `ContentPath` may point to a folder or a
`.zip` on disk instead.

## Building

To install the components see [Installation](#installation). `build.bat` is for work on the library: it
builds the packages, demos, tests and the help editor into `build\` and changes nothing in the IDE. It
calls `C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat`.

```
build.bat [target ...] [32|64]        without a target: all; without 32 or 64: both
```

| Target | What it does | Output |
|---|---|---|
| `core` (or `tests`) | Core package and tests (details below) | `build\Win32`, `build\Win64`, `build\Linux64`, `build\OSXARM64` |
| `vcl` | `CWSHelpCore`, `CWSHelpVcl`, `dclCWSHelpVcl` packages and `VclDemo` | `build\Win32`, `build\Win64` (packages in `pkg`) |
| `vclfluent` | the packages with `CWSHelpVclFluent`, and `VclFluentDemo`. The library is searched in `%CWSVCL_LIB%`, by default in the CatalogRepository of the current user | `build\VclFluent\<platform>` |
| `fmx` | `CWSHelpCore`, `CWSHelpFmx`, `dclCWSHelpFmx` packages and `FmxDemo`; FMX units for Linux64 and macOS ARM64 (compile only) | `build\Fmx\<platform>` |
| `fmxwinui` | the packages with `CWSHelpFmxWinUI`, and `FmxWinUIDemo`; the unit for macOS ARM64 (compile only). The library is searched in `%CWSFMX_LIB%`, by default in the CatalogRepository of the current user | `build\FmxWinUI\<platform>` |
| `editor` | `CWSHelpEditorTests` with their run, and the help editor (needs `%CWSFMX_LIB%`) | `build\Editor\<platform>` |
| `all` | all of these in this order, stops at the first failure | |

What needs a library that is not found is skipped with a note, and that is not an error. The exit code
is 0 only when everything else was built and all tests passed. Our units are compiled with warnings and
hints enabled (`-W+ -H+`). Different targets can run at the same time, except `core` and `vcl`: they share
their output folders.
### Core build and tests

`build.bat core`:

1. compiles the runtime package `Packages\CWSHelpCore.dpk` (it requires only `rtl`) for Win32
   and Win64,
2. compiles all Core units with `dcclinux64` and `dccosxarm64` (units only, no linking),
3. packs `Samples\Content` into `Samples\HelpPack.zip` (PowerShell `Compress-Archive`; used by the
   zip source tests),
4. compiles the console test runner `Tests\CWSHelpCoreTests.dpr` for Win32 and Win64,
5. runs the test runner on both platforms.

Everything is compiled with warnings and hints enabled (`-W+ -H+`). All output goes to
`build\<platform>`. The test runner is self-contained and does not need DUnitX. It runs every test
twice: the second pass counts heap blocks to find leaks in each test.
`ReportMemoryLeaksOnShutdown` is also enabled. Pass a filter to run a subset of the tests, for
example `build\Win32\CWSHelpCoreTests.exe Search.`. The exit code is the number of failed tests.

## Demos

Build with `build.bat` (or only one target, e.g. `build.bat vcl`), then run:

* `build\Win32\VclDemo.exe` and `build\Win64\VclDemo.exe` (VCL)
* `build\VclFluent\Win32\VclFluentDemo.exe` and `build\VclFluent\Win64\VclFluentDemo.exe` (VCL, Fluent look; target `vclfluent`)
* `build\Fmx\Win32\FmxDemo.exe` and `build\Fmx\Win64\FmxDemo.exe` (FMX)
* `build\FmxWinUI\Win32\FmxWinUIDemo.exe` and `build\FmxWinUI\Win64\FmxWinUIDemo.exe` (FMX, WinUI 3 look; target `fmxwinui`)

The demos walk up from the executable folder to find `Samples\Content` (and `HelpPack.zip`
for the zip mode), show an embedded `TCWSHelpContainer`, and have a `TCWSHelpManager` so that F1
on the sample controls (they have `HelpContext` set) opens the help window. The check boxes
switch dark mode, code wrapping, highlighting, outline, the zip source and (VCL) the render
mode and zoom. Debug builds report memory leaks on exit.

**Switches** (`-name` or `-name=value`, the same for all demos):

| Switch | Effect |
|---|---|
| `-dark` | dark style sheet |
| `-zip` | load `Samples\HelpPack.zip` instead of the folder |
| `-topic=id` | open a topic (`id#anchor` works too) |
| `-find=text` | find text in the current topic |
| `-scroll=N` | scroll to `N` logical pixels |
| `-zoom=N` | zoom in percent |
| `-search=text`, `-open=N` | run a search on the Search tab, open result `N` |
| `-helpsearch=text` | open the help window on the Search tab |
| `-f1=N`, `-f1=Name` | focus the control with `HelpContext = N` or with that name (not in FmxWinUIDemo and VclFluentDemo) and press F1 |
| `-tree=name:value,...` | options of the contents tree from the start, e.g. `-tree=ShowHeadings:0,RowHeight:40` |
| `-treelater=name:value,...` | the same at run time, one after another every 500 ms, the first one after 1.5 s |
| `-menu` | FmxWinUIDemo and VclFluentDemo: open the "Tree options" menu |
| `-autoclose=ms` | close the demo after a delay (for automated runs) |
| `-light`, `-accent=RRGGBB` | FmxWinUIDemo and VclFluentDemo: light theme, accent colour of the application (without `-dark` / `-light` it follows Windows) |
| `-gdi` | VclDemo and VclFluentDemo: force the GDI render mode |
| `-focusfind`, `-nooutline`, `-notoolbar`, `-scale=N`, `-toggle=ms` | VclFluentDemo only: focus the find box, hide the left panel or the toolbar, scale the controls to `N` percent, switch between light and dark at that interval |
| `-appctx=N` | VclDemo only: call `Application.HelpContext(N)` |

## Known limitations / TODO

* **Designer**: relative paths are resolved against the active project, also for a form of another project of
  the group. Changed help files are shown after **Reload help** or after the form is opened again.
* **VCL**: scroll bars are not skinned when a custom VCL style is active (native bars are used; the
  Fluent look has its own).
* **Fluent look**: headings are bold and there are no hover animations, as in the WinUI look. Rows of the
  tree and the results scroll by whole rows. The hints stay native.
* **VCL**: the GDI render mode has no anti-aliased rounded shapes (rounded corners, borders).
* **Contents tree**: `HotTrack` has no effect in the native looks. The headings are a flat list, not nested
  by level. The native VCL tree rounds `RowHeight` down to an even number of device pixels.
* **FMX**: the default scroll bars stay light in a dark chrome (the WinUI look has its own).
* **WinUI look**: headings are bold (the style sheet has no semi-bold); hover and selection change at
  once, without the WinUI animations. As in the built-in look, the toolbar buttons and the tabs take
  no keyboard focus.
* **FMX / Linux**: the Linux FMX units are not compiled because FMXLinux is not installed
  (`build.bat fmx` compiles only `CWS.Help.Fmx.Platform` for Linux64 then); macOS ARM64 is compiled.
* **FMX**: the text baseline ascent is approximated on non-Windows platforms.
* An **external** `Project` must be set to `nil` on the containers and managers before it is freed.

* Parsing is pragmatic CommonMark: there are no HTML blocks, link reference definitions cannot
  interrupt a paragraph, and the rare edge cases of list item indentation (empty list items
  followed by blank lines) are simplified.
* Wide code blocks increase the document's `ContentWidth`, so the whole page scrolls
  horizontally instead of only the block. `WrapCodeBlocks` wraps code by characters (the wrap
  position is measured with the plain code font, also for bold tokens).
* Highlighting is lexical (no parsing): e.g. Pascal directives such as `read`/`write`/`name`
  are not keywords, and Delphi types are recognised by a word list and the `TFoo` / `IFoo` /
  `EFoo` naming convention.
* Search folding covers Latin-1 and Latin Extended-A (Polish, Czech, German, French, ...);
  other scripts are only lower-cased. There is no stemming, phrase search or persisted index.
* `TCWSHelpResourceSource` relies on `TResourceStream`; on macOS / Linux the resource must be
  linked the way the RTL supports for that platform.
* Images can be sized in pixels only (no `%`). Images are loaded synchronously through
  `ICWSHelpImageProvider` and cached by their source.
* The LinkHover style is applied only at paint time (colour and decoration), so it must not
  change the font metrics.
* There is no bidirectional or right-to-left text and no complex script shaping beyond what the
  adapter's text API does. Line breaks happen only at spaces, and over-long words are broken by
  character.

## Support the author

If CWSHelp is useful to you, you can support its development: [paypal.me/czeslaw80](https://paypal.me/czeslaw80).

## License

MIT with an attribution requirement (see [`LICENSE`](LICENSE)), the same license as the CWStudio FMX Components
Library. You may use, change and distribute CWSHelp in any project, also a commercial one, under two conditions:

1. keep the copyright notice and the license text in copies of the source code,
2. name the author somewhere visible in an application that uses the components, for example in its About box:

> Uses CWStudio components by Czesław Włudarczyk

One such line covers all CWStudio libraries in the application. The two optional libraries have license files of
their own in their repositories.
