# Text, headings and lists {#top}

The texts are written in Markdown: plain text with a few marks. The dialect follows CommonMark with the tables and callouts known from GitHub. This topic shows the basics, the next ones cover [links and images](topic:markdown-links), [tables and callouts](topic:markdown-tables) and [code](topic:markdown-code).

## Headings {#headings}

```markdown
# Title of the topic
## Section {#section}
### Subsection
```

There are six levels, `#` to `######`. Start every topic with one heading of level 1. The help window lists the headings of levels 2 and 3 under the current topic in the contents tree.

The name in `{#...}` is an anchor for links, see [Anchors](topic:markdown-links#anchors).

## Paragraphs {#paragraphs}

An empty line starts a new paragraph. A single line break in the source is only a space. For a line break inside a paragraph end the line with two spaces or a backslash, or write `<br>`.

## Emphasis {#emphasis}

| Source | Result |
|---|---|
| `*italic*` or `_italic_` | *italic* |
| `**bold**` | **bold** |
| `***both***` | ***both*** |
| `~~struck out~~` | ~~struck out~~ |
| `` `code` `` | `code` |

## Lists {#lists}

```markdown
- first
- second
  - nested, indented by two spaces

1. step one
2. step two

- [x] done
- [ ] still open
```

The result:

- first
- second
  - nested, indented by two spaces

1. step one
2. step two

- [x] done
- [ ] still open

In a numbered list a nested part must be indented as far as the text of its parent, so by three spaces after `1. `.

## Quotes and lines {#quotes}

A `>` at the start of the lines makes a quote:

> Text of the quote.

Three dashes, `---`, on a line of their own between empty lines draw a horizontal line. Directly below a text they make it a heading of level 2.

## Special characters {#escapes}

A backslash before a mark shows the mark itself: `\*` gives \*. The usual HTML names work for a number of characters, for example `&nbsp;` (space without a line break), `&copy;` (&copy;), `&rarr;` (&rarr;), `&times;` (&times;), and every character can be written by its number, for example `&#8364;` (&#8364;).

## What is not supported {#unsupported}

- HTML. Apart from `<br>` the tags are shown as text.
- Footnotes and definition lists.
- Text from right to left.
