# Links and images {#top}

## Kinds of links {#links}

| Source | Leads to |
|---|---|
| `[Setup](topic:install)` | The topic with the id `install` |
| `[Setup](topic:install#steps)` | The heading `steps` in that topic |
| `[Below](#steps)` | A heading in the same topic |
| `[Setup](install.md#steps)` | The same by file name, relative to the file of this topic |
| `[Page](https://example.com)` | A web page, opened in the browser |
| `[Mail](mailto:info@example.com)` | The mail program |
| `[Options](app:options?page=general)` | An action of the application |

For links between topics prefer `topic:` with the id. Such a link keeps working when the file is moved to another folder.

Web addresses that start with `http://` or `https://` become links without any marks. The form `<https://example.com>` works too.

A hint for the mouse pointer can follow the address in quotation marks: `[Page](https://example.com "Home page")`. A long address can be written separately:

```markdown
See the [manual][man].

[man]: https://example.com/a/long/address
```

## Links to the application {#app}

A link that starts with `app:` is handed to the application, which decides what to do. `app:options?page=general` arrives in the event `OnAppLink` as the action `options` with the parameter `page=general`. An example is in [TCWSHelpViewer](topic:viewer#events). Without a handler a click does nothing.

## Anchors {#anchors}

```markdown
## Installing on a server {#server}
```

The name in `{#...}` may contain letters, digits and the characters `-`, `_`, `:` and `.`. Without it the name is made from the heading, here `installing-on-a-server`, and a repeated name gets a number.

> [!TIP]
> Give an explicit anchor to every heading that is the target of a link. The link then survives a change of the heading, and it is the same in a translated help.

## Images {#images}

```markdown
![Main window](img/main.png)
![Main window](img/main.png){width=480}
![Icon](img/icon.png "Title"){width=16 height=16}
```

- The path is relative to the file of the topic.
- The text in the square brackets is shown when the image cannot be loaded.
- The size is in pixels, percentages are not supported. With one value the other one follows from the proportions. The braces must follow the bracket without a space.
- An image that is wider than the text is made smaller.

PNG and JPG are safe in VCL and in FMX. An image becomes a link when it stands in the text of one: `[![Icon](img/icon.png)](topic:index)`.
