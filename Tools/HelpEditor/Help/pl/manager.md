# TCWSHelpManager i okno pomocy {#top}

Manager otwiera pomoc w osobnym oknie. Na formularzu nie jest widoczny i wystarczy jeden na aplikację, położony na głównym formularzu.

![Okno pomocy z wynikami szukania, FMX](img/fmx-help.png)

## Właściwości {#properties}

| Właściwość | Znaczenie |
|---|---|
| `ContentPath` | Folder lub plik zip z pomocą |
| `ResourceName` | Nazwa [zasobu w exe](topic:packaging#resource). Ma pierwszeństwo przed `ContentPath` |
| `Active` | `True` wczytuje pomoc i podłącza F1 |
| `FormCaption` | Tytuł okna. Pusty: tytuł projektu, a gdy i jego brakuje, słowo *Help* lub *Pomoc* |
| `HomeTopic` | Pierwszy temat. Pusty: temat startowy projektu |
| `StylePreset` | `hspLight` lub `hspDark` |
| `TreeOptions` | [Opcje drzewa spisu treści](topic:container#tree-options) |
| `Texts` | [Język i teksty](topic:container#texts) okna |
| `FollowVclStyle` | Tylko VCL: kolory aktywnego stylu VCL zamiast `StylePreset` |
| `HandleF1` | Tylko FMX: `False` pozostawia klawisz F1 aplikacji |

## Otwieranie pomocy {#open}

```pascal
HelpManager.ShowHelp;                    // temat startowy albo ostatnio oglądany
HelpManager.ShowTopic('install#steps');  // id, id z kotwicą albo słowo kluczowe
HelpManager.ShowContext(200);            // według numeru kontekstu
HelpManager.ShowSearch('database');      // karta szukania z tym tekstem
HelpManager.ShowHelpFor(ButtonHelp);     // to, co F1 otworzyłby dla tej kontrolki
HelpManager.HideHelp;
```

Metody `Show` zwracają `False`, gdy nie udało się pokazać tego, o co proszono, na przykład gdy temat nie istnieje albo `Active` ma wartość `False`.

## Okno pomocy {#window}

Cała aplikacja ma jedno okno pomocy, `TCWSHelpForm.Instance`. Nie blokuje ono pozostałych okien. `Esc` je zamyka, a następne wywołanie pokazuje je ponownie. `TCWSHelpForm.Instance.Container` to [kontener](topic:container) w tym oknie.

> [!NOTE] Uwaga
> Gdy otwarty jest formularz modalny, pozostałe okna aplikacji są zablokowane. To, czy można wtedy używać okna pomocy, zależy od kolejności otwierania okien, dlatego warto to wypróbować z oknami dialogowymi własnej aplikacji.

Do podłączenia zdarzeń okna służy `OnApplyStyle`. Występuje przy każdym wczytaniu stylu do okna, także gdy okno powstało na nowo. W kodzie:

```pascal
procedure TMainForm.ConnectHelpEvents;
begin
  HelpManager.OnApplyStyle := HelpApplyStyle;   // przed pierwszym ShowHelp lub F1
end;

procedure TMainForm.HelpApplyStyle(Sender: TObject; AForm: TCWSHelpForm);
begin
  AForm.Container.OnAppLink := HelpAppLink;     // linki postaci app:action?name=value
end;
```

`HelpAppLink` jest pokazane w temacie o [zdarzeniach TCWSHelpViewer](topic:viewer#events).

## Błędy {#errors}

| Problem | Co się dzieje |
|---|---|
| Folder lub plik zip z `ContentPath` nie istnieje | Nie ma wyjątku. Okno pomocy otwiera się ze stroną *Nie znaleziono treści pomocy* i ścieżką |
| W folderze lub pliku zip nie ma tematów | Nie ma wyjątku. Okno pomocy otwiera się ze stroną *Brak tematów pomocy* |
| Plik zip lub `help.json` jest uszkodzony | `Active := True` zgłasza wyjątek |
| Zasób z `ResourceName` nie istnieje | `Active := True` zgłasza wyjątek |

`ShowHelp` zwraca przy takiej stronie `True`, a `ShowTopic`, `ShowContext` i `ShowSearch` zwracają `False`. Otwiera ją także F1. Po poprawieniu `ContentPath` następne wywołanie pokazuje pomoc.

Aplikacja, która ma się uruchamiać także bez pomocy i wyłączać wtedy przycisk pomocy, sprawdza ścieżkę i przechwytuje wyjątek:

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

Jeżeli `Active` ustawiono na `True` w Object Inspectorze, wyjątek pojawia się podczas wczytywania formularza. Dlatego lepiej ustawiać `ContentPath` i `Active` w `OnCreate`.

## Jeden projekt dla kilku komponentów {#project}

Projekt utworzony w kodzie może służyć jednocześnie managerowi i kontenerom. Jest wtedy wczytywany tylko raz. Komponenty go nie zwalniają:

```pascal
// uses CWS.Help.Core.Project;  FProject: TCWSHelpProject to pole formularza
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

> [!IMPORTANT] Ważne
> Przed zwolnieniem projektu trzeba go odłączyć od wszystkich komponentów, jak w `CloseProject`.
