# Differences between VCL and FMX {#top}

The classes have the same names, and most of the code can be copied. These points differ.

| Subject | VCL | FMX |
|---|---|---|
| Units | `CWS.Help.Vcl.*` | `CWS.Help.Fmx.*` |
| Alignment in code | `alClient` | `TAlignLayout.Client` |
| Who handles F1 | VCL itself | The manager, can be switched off with `HandleF1` |
| `HelpContext` of the form | Yes | No, only controls with a style |
| F1 without a number | Nothing happens | The help opens |
| F1 with an unknown number | A message of VCL | The search goes on to the parent |
| Parameter of `ShowHelpFor` | `TControl` | `TFmxObject` |
| Painting | Direct2D or GDI, `RenderMode` | The FMX canvas |
| Colours of the application style | `FollowVclStyle` | Not available |
| Toolbar and tree of the container | Controls of Windows | Painted, `ChromeTheme` and `ChromePalette` |
| Additional look | Fluent | WinUI 3 |
| Only here | `BorderStyle`, `IsUsingGdi` | `GetHeadings`, `OnStyleSheetChanged`, `HookForm`, `UnhookForm` |
| Platforms | Windows | Windows. The units also compile for macOS, which has not been tested |

## Help content {#content}

The help project is the same for both. One folder or one zip file can serve a VCL and an FMX application. For images use PNG or JPG.

## Moving code from VCL to FMX {#porting}

1. Change the units in `uses`.
2. Change `alClient` to `TAlignLayout.Client`.
3. Remove `HelpContext` of the forms, and set it on a control around the others, for example on a `TPanel`.
4. Remove `FollowVclStyle`, `RenderMode` and `BorderStyle`.

More on the two ways of F1 is in [F1 and context help](topic:f1).
