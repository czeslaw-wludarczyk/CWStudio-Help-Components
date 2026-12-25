# Topic properties {#top}

The panel at the bottom left shows the properties of the selected topic.

## Fields {#fields}

| Field | Meaning |
|---|---|
| **Title** | The name in the contents. The heading in the text is separate and does not change with it |
| **Id** | The name used by links (`topic:id`) and by the application. It must be unique, capital and small letters are the same |
| **File** | The Markdown file, relative to the help folder, for example `guide/setup.md`. Empty for a group |
| **Contexts** | Whole numbers for `HelpContext`, separated by commas, semicolons or spaces, for example `200, 201` |
| **Keywords** | One per line. They are for `HelpKeyword` in the application |
| **Home topic** | The page that the help opens first |

An id must not contain spaces or any of the characters `# ? : \ ( ) < > "`. A file name must end with `.md` or `.markdown` and must stay inside the help folder.

The home topic is not switched off but moved: select another topic and tick the box there. A group cannot be the home topic.

## Applying the changes {#apply}

**Apply** or `Enter` takes over the input, **Revert** or `Esc` restores the old values. In the field **Keywords** `Enter` starts a new line, so use the button there.

The input is also applied when another topic is selected, and before a save, a check or a move. If something is wrong, the editor stays at the topic and shows the reason above the fields.

The changes reach the disk with the next save.

## Changing the file {#file}

| Change | What the editor asks |
|---|---|
| The new file exists already | Whether to use the text of that file |
| The new file does not exist | **Rename** takes the text along, **Start a new file** begins an empty one |
| The field was emptied | Whether to make the topic a group. The file is not deleted |

With **Rename** the old file is removed when the project is saved, unless another topic uses it or another program has changed it.

## Updating links {#links}

When the id or the file changes, links in other topics may lead nowhere. The editor counts them and asks:

| Answer | Effect |
|---|---|
| **Update** | Corrects the links in all topics. If the text moves to another folder, also its own relative links and images |
| **Leave** | Changes the property only. The [check](topic:editor-check) will find the broken links |
| **Cancel** | Nothing changes |

The corrected texts are written with the next save, and each one can be undone in its own topic. Files that could not be changed are named.

> [!NOTE]
> The editor sees only the help project. When an id or a number is used in the program code, for example in `ShowTopic('install')`, change it there too.
