# Checking a project {#top}

**File > Check** (`F7`) looks for errors in the whole project and lists them below the text.

![The list of issues](img/editor-issues.png)

The check reads the files on the disk. If there are unsaved changes, the editor offers to save them first. With **Check without saving** the result describes the last saved state.

A double click on a row, or `Enter`, opens the topic and selects the place. Entries marked *(project)* concern the whole project, not one topic. **View > Issues** shows and hides the list.

## What is checked {#checked}

| Severity | Issue | What to do |
|---|---|---|
| Error | The file of a topic is missing | Restore it, or correct the field **File** |
| Error | Two topics have the same id | Change one of them |
| Error | The home topic does not exist | Tick **Home topic** for another topic |
| Error | A link leads to no topic | Correct the id in the link |
| Error | A link leads to a heading that does not exist | Correct the part after `#`, or give the heading that [anchor](topic:markdown-links#anchors) |
| Error | An image is missing | Copy it into the folder, or correct the path |
| Warning | Two topics use the same file | Usually a mistake in the field **File** |
| Warning | A context number is used twice | F1 can open only one of the topics |
| Warning | A Markdown file is not in the contents | Add a topic for it, or delete the file |

## What is not checked {#not-checked}

- Links to web pages and mail addresses.
- Links of the form `app:`, which only the application understands.
- Links to files other than Markdown.
- Whether the context numbers match the numbers in the application.

The check can also be started from the command line, see [Command line](topic:editor-commandline).
