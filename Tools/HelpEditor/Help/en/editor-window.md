# The editor window {#top}

![The window with a project open](img/editor-window.png)

## Parts of the window {#parts}

| Part | What it is for |
|---|---|
| Menu and buttons at the top | All commands. The buttons on the right repeat the most frequent ones: **New project**, **Open folder**, **Save**, **Check**, **Export as zip** |
| Contents tree, top left | The topics in the order and nesting that the reader will see, see [Topics](topic:editor-topics) |
| Properties, bottom left | Title, id, file, contexts and keywords of the selected topic, see [Topic properties](topic:editor-properties) |
| Text, middle | The Markdown text of the selected topic, see [Writing text](topic:editor-text) |
| Preview, right | The topic as the reader will see it, see [Preview](topic:editor-preview) |
| Pane below the text | Results of the check or of a search in all topics. It appears when there is something to show |
| Status bar | File name, encoding and line ends, caret position and messages |

The borders between the parts can be dragged with the mouse. The editor remembers the sizes, the window position and the state of **Word wrap**.

When the window is too narrow for all buttons, the ones that do not fit move to the button with three dots at the end of the row.

## Title bar and marks {#marks}

The title bar shows the title of the project and its folder. An asterisk before the title means that there are unsaved changes. In the contents tree:

- a dot marks a topic with unsaved changes,
- a house marks the home topic,
- a name in semi-bold is a group, an entry without text.

A command that cannot be used at the moment is grey. For example, **Move up** is grey for the first topic of a level.

## This help {#help}

**Help > Help contents** or `F1` opens this help at the topic about the part of the window that has the focus: the contents tree, the properties, the text, the find bar and its results, the issue list or the preview. With the focus elsewhere it opens at the start page.

**Help > English** and **Help > Polski** choose the language and open the help. When the help window is open already, it stays at the same topic. The choice is remembered. Until a language has been chosen, the help follows Windows: Polish on a Polish Windows, English otherwise.

The help is inside the program file, so it is also there when only the exe is copied to another computer. The help window follows this choice too. The menus and messages of the editor are in English in both cases.

## Light and dark {#theme}

The editor follows the app mode of Windows, light or dark. The switches `-light` and `-dark` fix it, see [Command line](topic:editor-commandline).
