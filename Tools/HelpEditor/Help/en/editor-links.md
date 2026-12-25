# Links and images in the editor {#top}

How links and images are written is described in [Links and images](topic:markdown-links). The commands below write them.

## Link to a topic {#topic}

1. Select the text that is to become the link, or place the caret.
2. Choose **Insert > Link to topic...** (`Ctrl+Shift+K`).
3. Type a part of the title or of the id to shorten the list. `Up` and `Down` move the selection.
4. If the link is to open a certain place, choose a heading in the list **Heading**.
5. Choose **Insert**.

The result looks like this:

```markdown
See [Topic properties](topic:editor-properties#links).
```

Without a selection the title of the topic or of the heading becomes the text of the link. Groups are not in the list because they have no page.

## Link to a web page {#web}

**Insert > Link** (`Ctrl+K`) makes the selected text a link and selects `https://`, so the address can be typed or pasted at once.

## Images {#images}

**Insert > Image...** asks for a file and inserts it with a relative path. An image outside the help folder has to be copied into it: the editor asks and puts it into the folder `img`. If the name is taken, the copy gets another one.

> [!NOTE]
> The copy is made at once, not with the next save. It stays in the folder even when the text is not saved.

The text between the square brackets is shown when the image is missing. The size can be added by hand after the closing bracket:

```markdown
![Settings window](img/settings.png){width=480}
```
