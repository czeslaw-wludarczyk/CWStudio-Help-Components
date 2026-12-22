# Installation guide {#top}

Back to the [start page](topic:index) or the [example](topic:example#tables).

## Requirements {#requirements}

- Windows 10 or later
- Delphi 13 (Studio 37.0) to build the demo
- Direct2D capable graphics driver (otherwise GDI is used)

## Steps {#steps}

1. Build `CWSHelpCore` and `CWSHelpVcl`.
2. Install `dclCWSHelpVcl` into the IDE.
3. Drop a `TCWSHelpContainer` on a form and set `ContentFolder`.

### Troubleshooting {#troubleshooting}

If the text looks blurry, switch `RenderMode` to `hrmDirect2D`.
