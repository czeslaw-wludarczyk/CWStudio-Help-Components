# Tables and callouts {#top}

## Tables {#tables}

```markdown
| Setting  | Default | Unit |
|:---------|:-------:|-----:|
| Timeout  | 30      | s    |
| Attempts | 3       |      |
```

| Setting  | Default | Unit |
|:---------|:-------:|-----:|
| Timeout  | 30      | s    |
| Attempts | 3       |      |

The second line separates the header and sets the alignment: `:---` left, `:---:` centred, `---:` right.

- Each row is one line of the source, and an empty line ends the table. For a line break in a cell write `<br>`.
- Cells may contain emphasis, code, links and images, but no lists and no paragraphs.
- A vertical bar inside a cell is written as `\|`, in code marks too.
- The marks do not have to be in line, that only makes the source easier to read.

The command **Insert > Table** inserts an empty table.

## Callouts {#callouts}

A callout is a quote with a mark in its first line. An own title can follow the mark:

```markdown
> [!NOTE]
> Text of the note.

> [!WARNING] Before the update
> Make a copy of the database.
```

There are five kinds:

> [!NOTE]
> `NOTE`: additional information.

> [!TIP]
> `TIP`: a better or faster way.

> [!IMPORTANT]
> `IMPORTANT`: something the reader has to know.

> [!WARNING]
> `WARNING`: something can go wrong.

> [!CAUTION]
> `CAUTION`: danger, for example loss of data.

Without an own title the title is the English name of the kind. In a help in another language write a title after the mark. It is plain text without formatting.
