# Szybki start: FMX {#top}

Wynikiem tych kroków jest formularz, w którym F1 otwiera pomoc na temacie odpowiednim dla kontrolki.

![Okno pomocy w aplikacji FMX](img/fmx-help.png)

## Kroki {#steps}

1. Utworzyć edytorem projekt pomocy w folderze `Help` obok pliku exe aplikacji.
2. Nadać jednemu z tematów kontekst `200`, zob. [Konteksty](topic:editor-properties#fields).
3. Utworzyć aplikację FMX (Multi-Device Application). Położyć na formularzu `TCWSHelpManager`, `TEdit` i `TButton` i nazwać je `HelpManager`, `EditName` i `ButtonHelp`. Formularz nazywa się `MainForm`.
4. Przypisać dwie poniższe procedury obsługi zdarzeń i uruchomić program.
5. Nacisnąć `F1` w polu edycji. Pomoc otworzy się na temacie z numerem 200. Gdy fokus jest gdzie indziej, otworzy się na temacie startowym albo na ostatnio oglądanym.

## Kod {#code}

```pascal
unit MainUnitFmx;

interface

uses
  System.SysUtils, System.Classes, System.IOUtils, FMX.Types, FMX.Controls,
  FMX.Controls.Presentation, FMX.Forms, FMX.StdCtrls, FMX.Edit,
  CWS.Help.Core.Style, CWS.Help.Fmx.HelpForm;

type
  TMainForm = class(TForm)
    HelpManager: TCWSHelpManager;
    EditName: TEdit;
    ButtonHelp: TButton;
    procedure FormCreate(Sender: TObject);
    procedure ButtonHelpClick(Sender: TObject);
  end;

var
  MainForm: TMainForm;

implementation

{$R *.fmx}

procedure TMainForm.FormCreate(Sender: TObject);
begin
  EditName.HelpContext := 200;   // sam formularz FMX nie ma HelpContext
  HelpManager.ContentPath := TPath.Combine(ExtractFilePath(ParamStr(0)), 'Help');
  HelpManager.StylePreset := hspLight;
  HelpManager.Active := True;
end;

procedure TMainForm.ButtonHelpClick(Sender: TObject);
begin
  HelpManager.ShowTopic('index');
end;

end.
```

`ContentPath` może też wskazywać plik zip. Co się dzieje, gdy folderu brakuje albo jest uszkodzony, opisuje temat [Błędy](topic:manager#errors).

## Pomoc wewnątrz formularza {#embedded}

`TCWSHelpContainer` nie potrzebuje managera. W kodzie:

```pascal
uses CWS.Help.Fmx.Container;

procedure TMainForm.ShowEmbeddedHelp;
var
  LHelp: TCWSHelpContainer;
begin
  LHelp := TCWSHelpContainer.Create(Self);
  LHelp.Parent := Self;
  LHelp.Align := TAlignLayout.Client;
  LHelp.ContentPath := TPath.Combine(ExtractFilePath(ParamStr(0)), 'Help');
  LHelp.GoTopic('index');
end;
```

## Dalej {#next}

- [F1 i pomoc kontekstowa](topic:f1#fmx) wyjaśnia, jak manager znajduje temat.
- [Dołączanie pomocy do aplikacji](topic:packaging) opisuje, jak umieścić pomoc w exe.
- [Wygląd](topic:looks) opisuje ciemne kolory i WinUI 3.
