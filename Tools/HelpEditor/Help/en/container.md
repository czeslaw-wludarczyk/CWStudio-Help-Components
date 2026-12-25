# TCWSHelpContainer {#top}

The container is the whole help in one control: a toolbar with history and path, the contents tree, the search in all topics and a [viewer](topic:viewer). The help window of the [manager](topic:manager) contains one too.

## Content {#content}

| Property | Content |
|---|---|
| `Project` | A `TCWSHelpProject` created in code, see [One project for several components](topic:manager#project) |
| `ResourceName` | A zip file linked into the exe as a resource |
| `ContentPath` | A folder or a zip file |

When several are set, the first one in this order is used. Content that cannot be loaded gives a message in the control, not an exception. `Reload` loads it again.

## Navigation in code {#navigation}

| Method | Effect |
|---|---|
| `GoTopic('install')`, `GoTopic('install', 'steps')` | Opens a topic, the second form at a heading |
| `GoHome`, `GoBack`, `GoForward` | Home topic and history |
| `GoPreviousTopic`, `GoNextTopic` | In the order of the contents |
| `GoContext(200)`, `GoKeyword('setup')` | By number or keyword |
| `ShowSearchTab('text')`, `ShowContentsTab` | The two tabs on the left |

The `Go` methods return `False` when the target does not exist. `CurrentTopic` is the id of the topic that is shown, and `OnTopicChange` reports a change.

## Parts {#parts}

`ShowToolbar` and `ShowOutline` show or hide the toolbar and the left panel, `OutlineWidth` is the width of the panel. The properties of the viewer inside are under `Viewer`, for example `Viewer.Zoom`.

## Options of the contents tree {#tree-options}

`TreeOptions` is the same in the container and in the manager, in VCL and in FMX.

| Property | Default | Meaning |
|---|---|---|
| `ShowHeadings` | `True` | Lists the headings of the current topic under it |
| `HeadingMinLevel`, `HeadingMaxLevel` | 2, 3 | Which levels are listed |
| `ExpandOnLoad` | `True` | Opens the whole tree after loading |
| `ExpandCurrent` | `True` | Opens the entry of the current topic |
| `ShowExpandButtons` | `True` | Without the buttons the whole tree is always open |
| `ExpandGroupOnClick` | `True` | A click on a group opens or closes it |
| `SyncSelection` | `True` | The selection follows links, history and search |
| `HotTrack` | `True` | Highlight under the mouse, only with the [Fluent or WinUI look](topic:looks) |
| `ShowHints` | `True` | A hint with the whole title when it is cut off |
| `Indent`, `RowHeight` | 0 | Sizes in pixels at 100% scaling, 0 is the size of the look |

```pascal
HelpContainer.TreeOptions.BeginUpdate;
try
  HelpContainer.TreeOptions.HeadingMaxLevel := 2;
  HelpContainer.TreeOptions.ExpandOnLoad := False;
finally
  HelpContainer.TreeOptions.EndUpdate;
end;
```

## Colours in FMX {#chrome}

In VCL the toolbar and the tree are the usual controls of Windows. In FMX the container paints them, and `ChromeTheme` sets their colours: `cctAuto` follows the style sheet of the viewer, `cctLight` and `cctDark` are fixed, `cctCustom` uses the colours assigned to `ChromePalette`.

```pascal
// FMX
HelpContainer.Viewer.StyleSheet.LoadPreset(hspDark);
HelpContainer.ChromeTheme := cctAuto;
```

## Events {#events}

`OnLinkClick`, `OnAppLink` and `OnResolveImage` work as in the [viewer](topic:viewer#events). `OnTopicLink` has one more parameter, `AHandled`: with `True` the container does not open the topic.
