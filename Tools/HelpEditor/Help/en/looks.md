# Looks {#top}

## Light and dark {#presets}

Both the viewer and the manager have two presets:

```pascal
// uses CWS.Help.Core.Style
HelpManager.StylePreset := hspDark;
HelpContainer.Viewer.StyleSheet.LoadPreset(hspDark);
```

Single elements can be changed after that. The type of a colour is `TAlphaColor` in VCL too:

```pascal
// uses System.UITypes
HelpContainer.Viewer.StyleSheet.H1.Color := $FF0B5394;
```

`SaveToJSON` and `LoadFromJSON` of the style sheet write and read all settings as text. A text with only some of the elements changes only these.

The context menu of the edits *Find in topic* and *Search all topics* follows the help: when the help is dark, the menu is dark. This works in VCL and in FMX, with VCL styles and with the two looks described below. When you assign your own `PopupMenu` to an edit, that menu is used.

## VCL styles {#vcl-styles}

Only VCL: with `FollowVclStyle` the help takes the colours of the active VCL style. The viewer and the manager have the property. In the manager it replaces `StylePreset`.

```pascal
HelpManager.FollowVclStyle := True;
HelpContainer.Viewer.FollowVclStyle := True;
```

## Fluent look for VCL {#fluent}

The unit `CWS.Help.Vcl.Fluent` gives the help the look of Windows 11 in the colours of the CWStudio Components Library. The unit is in the package `CWSHelpVclFluent`, and the library is a separate product.

```pascal
// VCL, uses CWS.Help.Vcl.Fluent
TCWSHelpFluentSkin.Attach(HelpManager);
TCWSHelpFluentSkin.Attach(HelpContainer);
```

The help follows `FluentApplyTheme`, `FluentSetDarkMode` and `FluentApplySystemTheme` within a quarter of a second. With this look `StylePreset` and `FollowVclStyle` have no effect.

## WinUI 3 look for FMX {#winui}

The unit `CWS.Help.Fmx.WinUI` does the same for FMX with the CWStudio FMX Components Library. The unit is in the package `CWSHelpFmxWinUI`. This help window and the editor use this look.

```pascal
// FMX, uses CWS.Help.Fmx.WinUI
TCWSHelpWinUISkin.Attach(HelpManager);
TCWSHelpWinUISkin.Attach(HelpContainer);
```

![Help window with the WinUI 3 look](img/winui-help.png)

The colours come from the form `TCWSFMXFormWinUI` around the control or, for the manager, from the form that owns it. On other forms they follow the application accent and the app mode of Windows. Changes are followed while the program runs.

## Notes on both {#both}

- `Attach` returns the look, and the control frees it. A second call returns the same one.
- A change of the theme writes the whole style sheet again. Put your own changes into the event `OnThemeApplied`, which also fires when it is assigned:

```pascal
procedure TMainForm.HelpThemeApplied(Sender: TObject);
begin
  HelpContainer.Viewer.StyleSheet.H1.Color := $FF0B5394;
end;
```

- Applications that use CWSHelp or one of the two libraries must show the text "Uses CWStudio components by Czesław Włudarczyk".
