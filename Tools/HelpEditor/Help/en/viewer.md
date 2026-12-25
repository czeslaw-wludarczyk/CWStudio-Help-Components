# TCWSHelpViewer {#top}

The viewer shows one Markdown text. It knows nothing about contents and search in all topics, that is the task of [TCWSHelpContainer](topic:container), which contains a viewer.

## Where the text comes from {#content}

| Member | Use |
|---|---|
| `FileName` | A Markdown file. It is loaded when the property is set and when the form is loaded |
| `Lines` | A text stored in the form |
| `Markdown` | The same text as one string, only in code |
| `LoadFromFile`, `LoadFromStream` | Loading in code |

The last assignment wins: a new text in `Lines` empties `FileName`. `Reload` reads the file again.

A file named in `FileName` that does not exist is not an exception: the viewer shows a message. `LoadFromFile` does raise an exception.

Images are searched in `BaseDirectory`. When it is empty, the folder of the loaded file is used. `BaseDirectory` alone shows nothing.

```pascal
HelpViewer.FileName := ExtractFilePath(ParamStr(0)) + 'changes.md';

HelpViewer.Markdown := '# Hello' + sLineBreak + sLineBreak + 'This is **Markdown**.';
```

This code is the same in VCL and in FMX.

## Properties {#properties}

| Property | Meaning |
|---|---|
| `Zoom` | Percent, 25 to 500. Also `ZoomIn`, `ZoomOut`, `ZoomReset` |
| `StyleSheet` | Fonts, colours and spacing, see [Looks](topic:looks) |
| `WrapCodeBlocks` | Wraps long lines of code, off by default |
| `HighlightCode` | Colours in code blocks, on by default |
| `SmoothScrolling` | Soft scrolling, on by default |

Only in VCL:

| Property | Meaning |
|---|---|
| `RenderMode` | `hrmAuto`, `hrmDirect2D` or `hrmGDI` (unit `CWS.Help.Vcl.Canvas`). Automatic means Direct2D, and GDI where it is not available |
| `FollowVclStyle` | Takes the colours of the active VCL style |
| `BorderStyle` | The border of the control |

Only in FMX: `GetHeadings` returns the headings of the text, and `OnStyleSheetChanged` reports a change of the style sheet.

## Finding {#find}

`FindText` marks all matches, goes to the first one and returns the count. `FindNext` and `FindPrevious` move on, `ClearFind` removes the marks.

```pascal
if HelpViewer.FindText('license') = 0 then
  HelpViewer.ClearFind;
```

## Events {#events}

| Event | When |
|---|---|
| `OnLinkClick` | Before every link. With `AHandled := True` the viewer does nothing more |
| `OnTopicLink` | A `topic:` link. A viewer without a container cannot open topics itself |
| `OnAppLink` | An `app:` link, with the action and the parameters |
| `OnResolveImage` | An image is needed: supply a file name or a stream. The viewer frees the stream |

A handler for the link `[Options](app:options?page=general)`, the same in VCL and in FMX:

```pascal
procedure TMainForm.HelpAppLink(Sender: TObject; const AAction: string; AParams: TStrings);
begin
  if AAction = 'options' then
    ShowOptions(AParams.Values['page']);
end;
```

`ShowOptions` stands for a method of the application. The types of the other events are in `CWS.Help.Core.Viewer` and `CWS.Help.Core.Document`.

Links to web pages open the browser without any code.
