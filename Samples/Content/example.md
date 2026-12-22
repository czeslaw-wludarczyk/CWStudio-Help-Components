# CWSHelp example manual {#top}

This page exercises **every feature** supported by the *CWSHelp* Markdown
dialect. Text can be *italic*, **bold**, ***both***, ~~struck out~~ or
`inline code`. Escapes work too: \*not emphasis\*, \# not a heading.
Entities: &copy; 2026 &mdash; &laquo;quoted&raquo; &#x2192; done.

A line ending with two spaces  
creates a hard break, as does a backslash\
or an HTML `<br>` tag:<br>like this.

Setext heading level 1
======================

Setext heading level 2
----------------------

## Links

- External: [Embarcadero](https://www.embarcadero.com "Delphi home")
- Bare URL: https://example.com/docs.
- Autolinks: <https://example.org> and <support@example.com>
- Anchor in this page: [back to top](#top), [to the tables](#tables)
- Another topic: [Installation guide](topic:install#requirements)
- Application action: [Open the options dialog](app:options?page=general)
- Reference style: [the manual][manual], [manual][] or just [manual].

[manual]: https://example.com/manual "The full manual"

## Images

Inline image ![app icon](img/icon.png){width=16 height=16} inside text.

![Main window](img/main-window.png "The main window"){width=480}

Clickable image: [![logo](img/logo.png){height=40}](https://example.com)

## Lists

1. First step
2. Second step with **bold** text
   - nested bullet
   - another one
     1. deeply nested number
3. Third step

* Loose list item one

* Loose list item two

  with a second paragraph.

### Task list

- [x] Install the application
- [x] Enter the licence key
- [ ] Configure the database connection

## Block quotes and callouts

> A plain block quote.
> It can span several lines
lazily, and contain *inline formatting*.
>
> > Nested quotes are supported.

> [!NOTE]
> Useful information that users should know.

> [!TIP] Keyboard shortcut
> Press **F1** anywhere to open the context help.

> [!IMPORTANT]
> Key information users need to know.

> [!WARNING]
> Urgent information that needs immediate attention.

> [!CAUTION] Data loss
> Deleting a project cannot be undone.
>
> - back up first
> - then delete

## Code

```pascal
procedure TMainForm.ShowHelp;
begin
  // Comments and    spacing are preserved.
  HelpViewer.ShowTopic('install#requirements');
end;
```

~~~
Tilde fences work as well.
~~~

    Indented code blocks
    are supported too.

## Tables {#tables}

| Shortcut | Action            | Available |
|:---------|:------------------|:---------:|
| `F1`     | Context help      |    yes    |
| `Ctrl+F` | Find in topic     |    yes    |
| `Ctrl+P` | Print the topic   |    no     |
| Pipe     | Escaped \| pipe   |    yes    |

Right aligned numbers:

| Item     | Price |
|----------|------:|
| Licence  | 99.00 |
| Support  |  9.50 |

## Headings with automatic ids

### Same title

### Same title

The two headings above get the ids `same-title` and `same-title-1`.

#### Level 4
##### Level 5
###### Level 6

---

*End of the example.* <span>Other HTML is shown literally.</span>
