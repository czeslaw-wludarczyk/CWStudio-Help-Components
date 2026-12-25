# Szybki start: VCL {#top}

Wynikiem tych kroków jest formularz, w którym F1 otwiera pomoc na temacie odpowiednim dla kontrolki.

![Okno pomocy w aplikacji VCL](img/vcl-help.png)

## Kroki {#steps}

1. Utworzyć edytorem projekt pomocy w folderze `Help` obok pliku exe aplikacji.
2. Nadać stronie startowej kontekst `100`, a innemu tematowi kontekst `200`, zob. [Konteksty](topic:editor-properties#fields).
3. Utworzyć aplikację VCL. Położyć na formularzu `TCWSHelpManager`, `TEdit` i `TButton` i nazwać je `HelpManager`, `EditName` i `ButtonHelp`. Formularz nazywa się `MainForm`.
4. Przypisać dwie poniższe procedury obsługi zdarzeń i uruchomić program.
5. Nacisnąć `F1` w polu edycji. Pomoc otworzy się na temacie z numerem 200.

## Kod {#code}

```pascal
unit MainUnitVcl;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  CWS.Help.Core.Style, CWS.Help.Vcl.HelpForm;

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

{$R *.dfm}

procedure TMainForm.FormCreate(Sender: TObject);
begin
  HelpContext := 100;            // dla kontrolek bez własnego numeru
  EditName.HelpContext := 200;
  HelpManager.ContentPath := ExtractFilePath(ParamStr(0)) + 'Help';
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
uses CWS.Help.Vcl.Container;

procedure TMainForm.ShowEmbeddedHelp;
var
  LHelp: TCWSHelpContainer;
begin
  LHelp := TCWSHelpContainer.Create(Self);
  LHelp.Parent := Self;
  LHelp.Align := alClient;
  LHelp.ContentPath := ExtractFilePath(ParamStr(0)) + 'Help';
  LHelp.GoTopic('index');
end;
```

## Dalej {#next}

- [F1 i pomoc kontekstowa](topic:f1#vcl) wyjaśnia, jak VCL znajduje temat.
- [Dołączanie pomocy do aplikacji](topic:packaging) opisuje, jak umieścić pomoc w exe.
- [Wygląd](topic:looks) opisuje ciemne kolory, style VCL i Fluent.
