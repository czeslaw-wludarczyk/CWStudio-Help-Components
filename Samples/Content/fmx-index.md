# CWSHelp FMX demo {#top}

Welcome to the **FireMonkey** viewer of *CWSHelp*. This page shows headings, `inline code`, lists,
tables, code blocks, callouts, images and links. Select text with the mouse, press Ctrl+C to copy,
use Ctrl+Plus / Ctrl+Minus or Ctrl+wheel to zoom.

## Lists {#lists}

- First item with a [link to the table](#tables)
- Second item with **bold** and ~~strikethrough~~
  - Nested item
  - Another nested item
- [x] Done task
- [ ] Open task

1. Step one
2. Step two
3. Step three

## Tables {#tables}

| Feature | Status | Notes |
|:--------|:------:|------:|
| Markdown | Done | CommonMark-like |
| Images | Done | PNG, JPG, BMP, GIF |
| Search | Done | Toolbar |

## Code {#code}

```pascal
procedure TForm1.ButtonClick(Sender: TObject);
begin
  HelpContainer.NavigateTo('fmx-second', 'details');
end;
```

## Callouts {#callouts}

> [!NOTE]
> This is a note with some `code` inside.

> [!TIP]
> Use the outline on the left to jump between sections.

> [!WARNING] Careful
> Warnings have a custom title here.

## Images {#images}

![Sample picture](fmx-img/sample.png "Generated sample"){width=320}

## Links {#links}

- External: [Embarcadero](https://www.embarcadero.com "Delphi home")
- Another topic: [Second topic](topic:fmx-second#details)
- Application action: [Show a message](app:hello?name=World)

> Block quote: the quick brown fox jumps over the lazy dog. The quick brown fox jumps over the lazy dog.

---

Final paragraph with a long text to test wrapping: Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat.
