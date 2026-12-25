# Find and replace {#top}

![The find bar with a match](img/editor-find.png)

**Edit > Find...** (`Ctrl+F`) opens the find bar, **Edit > Replace...** (`Ctrl+H`) opens it with a second row for the replacement. A selected text of one line is taken over as the text to find. `Esc` closes the bar.

The search works on the Markdown source, so it also finds link targets and image names. It looks for plain text, there are no patterns.

## In one topic {#topic}

With **This topic** the search runs while the text is being typed. The number beside the field shows the current match and the count, for example `3 / 12`.

- `Enter` or `F3` goes to the next match, `Shift+Enter` or `Shift+F3` to the previous one. After the last match the search continues at the top.
- **Match case** tells capital and small letters apart.
- **Whole word** ignores matches inside longer words.

## In all topics {#all}

1. Choose **All topics** in the list on the find bar.
2. Press `Enter`. The matches appear in the pane below the text with the topic, the line and the text.
3. Double-click a row, or press `Enter` on it, to open the place.

`F3` goes on into the next topic that has a match. The pane lists at most 1000 rows. **View > Search results** shows and hides it.

## Replacing {#replace}

**Replace** changes the current match and goes to the next one. **Replace all** changes all matches in the chosen range.

In all topics **Replace all** first asks and tells how many matches in how many topics are concerned. Files that are read-only or cannot be read are named and left alone.

> [!WARNING]
> Replacing in all topics also changes link targets and code. There is no single undo for it: every topic has to be undone on its own with `Ctrl+Z`. Nothing is on the disk until the project is saved.
