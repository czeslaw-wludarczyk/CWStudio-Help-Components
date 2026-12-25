# Topics and the contents tree {#top}

The tree on the left is the table of contents of the help. The reader sees the topics in the same order and nesting.

## Adding {#add}

| Command | Where the new entry goes |
|---|---|
| **New topic...** (`Ctrl+T`) | After the selected topic, on the same level |
| **New subtopic...** | Inside the selected topic, as the last one |
| **New group...** | After the selected topic, on the same level, without a text |

The editor asks for the title and makes the id and the file name from it: small letters, no accents, dashes instead of spaces. The title *Installing on a server* gives the id `installing-on-a-server` and the file `installing-on-a-server.md`. If the id is taken, a number is added. Both can be changed in the [properties](topic:editor-properties).

The file is created with the next save.

## Groups {#groups}

A group has a title but no page. In the help window a click on a group opens or closes it. A link to a group opens the first topic inside it that has a text. A group becomes a topic when a file name is entered in its properties.

## Moving {#move}

With the mouse, drag a topic to another place:

- the upper edge of a row puts it before that topic,
- the lower edge puts it after that topic,
- the middle puts it inside, as the last subtopic,
- the empty area below the tree puts it at the end.

`Esc` cancels the move. A topic moves together with its subtopics and cannot be put into one of them.

With the commands of the menu **Topic** or with the keyboard in the tree:

| Command | Keys in the tree | Effect |
|---|---|---|
| **Move up**, **Move down** | `Ctrl+Up`, `Ctrl+Down` | Changes the order within the level |
| **Move one level out** | `Ctrl+Left` | Puts the topic after its parent |
| **Move one level in** | `Ctrl+Right` | Makes it the last subtopic of the topic before it |

Moving in the tree changes only the contents. The file stays in its folder and links keep working.

## Removing {#remove}

**Topic > Remove...** (`Delete` in the tree) takes the topic and its subtopics out of the contents after a question.

> [!IMPORTANT]
> The files stay on the disk, and the [check](topic:editor-check) then reports them as unused. A new topic that has never been saved has no file: its text is lost. Changes in the tree cannot be undone.

When the home topic is removed, the first topic with a text becomes the home topic.

## Keyboard in the tree {#keys}

The arrow keys, `Home`, `End`, `PgUp` and `PgDn` move the selection. `Left` closes a branch or goes to the parent, `Right` opens it or goes to the first subtopic. A letter jumps to the next title that starts with it. `Insert` adds a topic, `Delete` removes one. The right mouse button and the menu key open the menu with the topic commands.
