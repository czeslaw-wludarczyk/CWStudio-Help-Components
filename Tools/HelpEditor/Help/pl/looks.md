# Wygląd {#top}

## Jasny i ciemny {#presets}

Zarówno przeglądarka tekstu, jak i manager mają dwa gotowe zestawy stylów:

```pascal
// uses CWS.Help.Core.Style
HelpManager.StylePreset := hspDark;
HelpContainer.Viewer.StyleSheet.LoadPreset(hspDark);
```

Potem można zmieniać pojedyncze elementy. Kolor ma typ `TAlphaColor`, także w VCL:

```pascal
// uses System.UITypes
HelpContainer.Viewer.StyleSheet.H1.Color := $FF0B5394;
```

Metody `SaveToJSON` i `LoadFromJSON` arkusza stylów zapisują i wczytują wszystkie ustawienia jako tekst. Tekst, który zawiera tylko część elementów, zmienia tylko te elementy.

Menu kontekstowe pól *Znajdź w temacie* i *Szukaj w całej pomocy* dopasowuje się do pomocy: gdy pomoc jest ciemna, menu też jest ciemne. Działa to w VCL i w FMX, ze stylami VCL i z oboma wyglądami opisanymi niżej. Jeżeli do pola przypisano własne `PopupMenu`, używane jest to menu.

## Style VCL {#vcl-styles}

Tylko w VCL: z `FollowVclStyle` pomoc przejmuje kolory aktywnego stylu VCL. Tę właściwość mają przeglądarka tekstu i manager. W managerze zastępuje ona `StylePreset`.

```pascal
HelpManager.FollowVclStyle := True;
HelpContainer.Viewer.FollowVclStyle := True;
```

## Wygląd Fluent dla VCL {#fluent}

Moduł `CWS.Help.Vcl.Fluent` nadaje pomocy wygląd Windows 11 w kolorach CWStudio Components Library. Moduł jest w pakiecie `CWSHelpVclFluent`, a biblioteka jest osobnym produktem.

```pascal
// VCL, uses CWS.Help.Vcl.Fluent
TCWSHelpFluentSkin.Attach(HelpManager);
TCWSHelpFluentSkin.Attach(HelpContainer);
```

Pomoc dopasowuje się do `FluentApplyTheme`, `FluentSetDarkMode` i `FluentApplySystemTheme` w ciągu ćwierć sekundy. Przy tym wyglądzie `StylePreset` i `FollowVclStyle` nie działają.

## Wygląd WinUI 3 dla FMX {#winui}

Moduł `CWS.Help.Fmx.WinUI` robi to samo w FMX z CWStudio FMX Components Library. Moduł jest w pakiecie `CWSHelpFmxWinUI`. Tego wyglądu używają to okno pomocy i edytor.

```pascal
// FMX, uses CWS.Help.Fmx.WinUI
TCWSHelpWinUISkin.Attach(HelpManager);
TCWSHelpWinUISkin.Attach(HelpContainer);
```

![Okno pomocy w wyglądzie WinUI 3](img/winui-help.png)

Kolory pochodzą z formularza `TCWSFMXFormWinUI`, na którym leży kontrolka, a w przypadku managera z formularza, który jest jego właścicielem. Na innych formularzach odpowiadają kolorowi wiodącemu aplikacji i trybowi aplikacji w Windows. Zmiany są uwzględniane w trakcie działania programu.

## Uwagi do obu {#both}

- `Attach` zwraca obiekt wyglądu, który zwalnia kontrolka. Drugie wywołanie zwraca ten sam obiekt.
- Zmiana motywu zapisuje na nowo cały arkusz stylów. Własne zmiany trzeba umieścić w zdarzeniu `OnThemeApplied`, które występuje także w chwili przypisania:

```pascal
procedure TMainForm.HelpThemeApplied(Sender: TObject);
begin
  HelpContainer.Viewer.StyleSheet.H1.Color := $FF0B5394;
end;
```

- Aplikacje używające CWSHelp lub jednej z tych dwóch bibliotek muszą pokazywać tekst "Uses CWStudio components by Czesław Włudarczyk".
