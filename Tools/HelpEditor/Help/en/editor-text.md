# Writing text {#top}

The middle of the window holds the Markdown text of the topic. The [preview](topic:editor-preview) on the right follows shortly after typing. What can be written is described in [Text, headings and lists](topic:markdown-basics).

## Formatting commands {#commands}

The commands are in the menu **Insert** and on the buttons above the text.

| Command | Keys | Effect |
|---|---|---|
| **Heading 1** to **Heading 3** | `Ctrl+1` to `Ctrl+3` | Makes the lines headings of that level. The same level again removes the heading |
| **Bold**, **Italic** | `Ctrl+B`, `Ctrl+I` | Puts the marks around the selection or the word at the caret, or removes them |
| **Code** | | The same with code marks. Several selected lines become a code block |
| **Bulleted list**, **Numbered list** | | Makes the selected lines a list, or removes the marks |
| **Table** | | Inserts an empty table with 3 columns below the line of the caret |
| **Link**, **Link to topic...**, **Image...** | `Ctrl+K`, `Ctrl+Shift+K` | See [Links and images](topic:editor-links) |

`Tab` indents the selected lines by two spaces, `Shift+Tab` takes the indent back. Without a selection `Tab` inserts two spaces.

A code block made with **Code** has no language. Write it after the three opening marks, for example `pascal`, to get [colours](topic:markdown-code).

**View > Word wrap** switches the wrapping of long lines. It changes only the view, not the text.

## Undo for each topic {#undo}

`Ctrl+Z` undoes, `Ctrl+Y` repeats. Every topic has its own steps, so a return to another topic does not lose them, and saving does not clear them. The selection and the scroll position are kept for each topic too.

The steps are lost when the project is closed and when the file was changed by another program and is read again. A topic keeps at most 1000 steps.

> [!NOTE]
> Undo works on the text only. Changes in the contents tree and in the properties cannot be undone.
