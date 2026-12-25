# Projects {#top}

A help project is a folder. It contains `help.json` with the table of contents, one Markdown file per topic and the images. There is no other format to export to: the components read the same files.

## Creating a project {#new}

1. Choose **File > New project...** (`Ctrl+N`).
2. Pick a folder, for example `Help` in the folder of the application.
3. Enter the title. It is shown in the caption of the help window.

The editor writes `help.json` and `index.md` with the first topic at once. An `index.md` that is already in the folder is kept and used. A folder that has a project already is refused: open it instead.

## Opening a project {#open}

**File > Open folder...** (`Ctrl+O`) opens any folder with Markdown files. **File > Open recent** lists the last 8 folders.

- Without `help.json` the editor builds a flat list from the `.md` files of the folder. The first **Save** creates `help.json`.
- A project file named `toc.json` is used and kept under that name.
- A zip archive cannot be edited. Extract it first and open the folder.

## Saving {#save}

**File > Save** (`Ctrl+S`) writes the changed texts and then the project file. Nothing is written to the disk before that, with two exceptions: a new project and [images copied into the help folder](topic:editor-links#images).

- New files are UTF-8 with Windows line ends. Existing files keep their encoding and line ends.
- An ANSI file becomes UTF-8 when the text contains characters that do not fit into ANSI.
- A file that cannot be written back exactly is opened read-only. The status bar says so.
- Properties in `help.json` that the editor does not know are kept.

Before the project is closed the editor asks whether to save the changes.

## When another program changes a file {#conflicts}

When the editor window becomes active, it reads the files that were changed outside, provided that they have no unsaved changes in the editor. The undo steps of such a text are lost.

If a file was changed in both places, **Save** asks for each one:

| Answer | Effect |
|---|---|
| **Overwrite** | The text from the editor replaces the file |
| **Skip** | The file stays as it is, the change stays in the editor as unsaved |
| **Cancel** | Nothing is saved at all |

All questions come before the first file is written.

## Title of the project {#title}

**File > Project title...** changes the title. The title of the project does not depend on the title of the home topic.

## Export as zip {#export}

**File > Export as zip...** packs the project into one file for `ContentPath` or for a resource in the exe, see [Packaging the help](topic:packaging).

- Unsaved changes have to be saved first, the editor asks about it.
- The archive must be outside the help folder. The suggested place is the parent folder.
- Files and folders whose name starts with a dot, `__history`, `__recovery`, `*.bak` and `*.tmp` are left out.

> [!TIP]
> Run the [check](topic:editor-check) before the export. The export itself does not look for errors.
