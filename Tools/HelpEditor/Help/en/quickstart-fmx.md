# Quick start for FMX {#top}

The result of these steps is a form where F1 opens the help at the topic that fits the control.

![Help window of an FMX application](img/fmx-help.png)

## Steps {#steps}

1. Create a help project with the editor in the folder `Help` next to the exe of the application.
2. Give one of the topics the context `200`, see [Contexts](topic:editor-properties#fields).
3. Create a multi-device application. Put a `TCWSHelpManager`, a `TEdit` and a `TButton` on the form and name them `HelpManager`, `EditName` and `ButtonHelp`. The form is called `MainForm`.
4. Assign the two event handlers below and run the program.
5. Press `F1` in the edit. The help opens at the topic with the number 200. With the focus elsewhere it opens at the home topic, or at the topic shown last.

## The code {#code}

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
  EditName.HelpContext := 200;   // an FMX form itself has no HelpContext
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

`ContentPath` can also name a zip file. What happens when the folder is missing or damaged is described in [Errors](topic:manager#errors).

## Help inside a form {#embedded}

`TCWSHelpContainer` needs no manager. In code:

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

## Next {#next}

- [F1 and context help](topic:f1#fmx) explains how the manager finds the topic.
- [Packaging the help](topic:packaging) puts the help into the exe.
- [Looks](topic:looks) covers dark colours and WinUI 3.
