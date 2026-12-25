# TCWSHelpManager and the help window {#top}

The manager opens the help in a window of its own. It is not visible on the form, and one per application is enough: put it on the main form.

![Help window with a search, FMX](img/fmx-help.png)

## Properties {#properties}

| Property | Meaning |
|---|---|
| `ContentPath` | A folder or a zip file with the help |
| `ResourceName` | The name of a [resource in the exe](topic:packaging#resource). It wins over `ContentPath` |
| `Active` | `True` loads the help and connects F1 |
| `FormCaption` | Caption of the window. Empty: the title of the project, and without one the word *Help* or *Pomoc* |
| `HomeTopic` | The first topic. Empty: the home topic of the project |
| `StylePreset` | `hspLight` or `hspDark` |
| `TreeOptions` | [Options of the contents tree](topic:container#tree-options) |
| `Texts` | [Language and texts](topic:container#texts) of the window |
| `FollowVclStyle` | Only VCL: the colours of the active VCL style instead of `StylePreset` |
| `HandleF1` | Only FMX: `False` leaves the F1 key to the application |

## Opening the help {#open}

```pascal
HelpManager.ShowHelp;                    // home topic, or the topic shown last
HelpManager.ShowTopic('install#steps');  // id, id with an anchor, or a keyword
HelpManager.ShowContext(200);            // by context number
HelpManager.ShowSearch('database');      // the search tab with this text
HelpManager.ShowHelpFor(ButtonHelp);     // what F1 would open for this control
HelpManager.HideHelp;
```

The `Show` methods return `False` when what was asked for could not be shown, for example because the topic does not exist or `Active` is `False`.

## The help window {#window}

There is one help window for the whole application, `TCWSHelpForm.Instance`. It does not block the other windows. `Esc` closes it, and the next call shows it again. `TCWSHelpForm.Instance.Container` is the [container](topic:container) inside.

> [!NOTE]
> While a modal form is open, the other windows of the application are blocked. Whether the help window can be used then depends on the order in which the windows were opened, so try it with the dialogs of your application.

To connect events of the window, use `OnApplyStyle`. It fires each time the style is loaded into the window, also when the window was created anew. In code:

```pascal
procedure TMainForm.ConnectHelpEvents;
begin
  HelpManager.OnApplyStyle := HelpApplyStyle;   // before the first ShowHelp or F1
end;

procedure TMainForm.HelpApplyStyle(Sender: TObject; AForm: TCWSHelpForm);
begin
  AForm.Container.OnAppLink := HelpAppLink;     // links of the form app:action?name=value
end;
```

`HelpAppLink` is shown in [Events of the viewer](topic:viewer#events).

## Errors {#errors}

| Problem | What happens |
|---|---|
| The folder or the zip file in `ContentPath` does not exist | No exception. The help window opens with the page *Help content not found* and the path |
| The folder or the zip file has no topics | No exception. The help window opens with the page *No help topics* |
| The zip file or `help.json` is damaged | `Active := True` raises an exception |
| The resource in `ResourceName` does not exist | `Active := True` raises an exception |

With such a page `ShowHelp` returns `True`, and `ShowTopic`, `ShowContext` and `ShowSearch` return `False`. F1 opens it too. After `ContentPath` was corrected, the next call shows the help.

An application that should start without its help and disable its help button checks the path and catches the exception:

```pascal
procedure TMainForm.LoadHelp(const APath: string);
begin
  ButtonHelp.Enabled := False;
  if not DirectoryExists(APath) and not FileExists(APath) then
    Exit;
  try
    HelpManager.ContentPath := APath;
    HelpManager.Active := True;
    ButtonHelp.Enabled := True;
  except
    on E: Exception do
      Application.ShowException(E);
  end;
end;
```

If `Active` is set to `True` in the Object Inspector, the exception appears while the form is being loaded. For this reason it is better to set `ContentPath` and `Active` in `OnCreate`.

## One project for several components {#project}

A project created in code can be used by the manager and by containers together. It is then loaded only once. The components do not free it:

```pascal
// uses CWS.Help.Core.Project;  FProject: TCWSHelpProject is a field of the form
procedure TMainForm.OpenProject(const APath: string);
begin
  FProject := TCWSHelpProject.CreateFromPath(APath);
  HelpManager.Project := FProject;
  HelpManager.Active := True;
  HelpContainer.Project := FProject;
end;

procedure TMainForm.CloseProject;
begin
  HelpContainer.Project := nil;
  HelpManager.Active := False;
  HelpManager.Project := nil;
  FreeAndNil(FProject);
end;
```

> [!IMPORTANT]
> Take the project away from all components, as in `CloseProject`, before it is freed.
