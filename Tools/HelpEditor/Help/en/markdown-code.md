# Code {#top}

## Code in a sentence {#inline}

Single backticks mark a name or a key: `` `HelpContext` `` gives `HelpContext`. If the code contains a backtick, put two around it.

## Code blocks {#blocks}

Three backticks on a line of their own start a block and end it. The name of a language after the opening ones turns on the colours:

````markdown
```pascal
if Help.GoTopic('install') then
  Caption := 'Installation';
```
````

```pascal
if Help.GoTopic('install') then
  Caption := 'Installation';
```

Spaces and line breaks stay as they are, and no marks are interpreted inside. Lines indented by four spaces are a code block too, but without a language.

To show the backticks themselves, use more of them outside, as in the example above, or three tildes `~~~`.

## Languages {#languages}

| Language | Names |
|---|---|
| Pascal | `pascal`, `delphi`, `pas`, `objectpascal`, `dpr`, `freepascal`, `fpc` |
| SQL | `sql`, `mysql`, `tsql`, `pgsql`, `postgresql`, `postgres`, `sqlite`, `plsql`, `firebird`, `interbase` |
| JSON | `json`, `jsonc`, `json5` |
| XML and HTML | `xml`, `html`, `htm`, `xhtml`, `svg`, `xaml`, `xsd`, `xsl`, `xslt`, `plist`, `dproj`, `groupproj` |
| INI | `ini`, `cfg`, `conf`, `properties`, `toml`, `reg` |

Code in another language is shown without colours. The colours are switched off with `HighlightCode` of the viewer.

## Long lines {#long}

Long lines of code are not wrapped. They make the whole page wider, and a horizontal scroll bar appears. Keep the lines short, or set `WrapCodeBlocks` of the viewer to `True` in the application.
