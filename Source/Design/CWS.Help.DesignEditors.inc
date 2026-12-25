{ Property and component editors of both design-time packages, included by the Reg
  units: two packages must not contain the same unit when both are installed.
  Needs in the uses clause: System.SysUtils, System.Classes, System.UITypes,
  Vcl.Dialogs, DesignIntf, DesignEditors, ToolsAPI, CWS.Help.Core.Content and the
  unit with TCWSHelpViewer and TCWSHelpContainer of the framework. }

type
  /// <summary>A string property with a "..." button that chooses a path.</summary>
  TCWSHelpPathProperty = class(TStringProperty)
  protected
    /// <summary>Asks the user; APath is the current value as a full path.</summary>
    function Choose(var APath: string): Boolean; virtual; abstract;
  public
    function GetAttributes: TPropertyAttributes; override;
    procedure Edit; override;
  end;

  /// <summary>A Markdown file.</summary>
  TCWSHelpFileNameProperty = class(TCWSHelpPathProperty)
  protected
    function Choose(var APath: string): Boolean; override;
  end;

  /// <summary>A folder.</summary>
  TCWSHelpFolderProperty = class(TCWSHelpPathProperty)
  protected
    function Choose(var APath: string): Boolean; override;
  end;

  /// <summary>Help content: a folder or a .zip file, asked first.</summary>
  TCWSHelpContentPathProperty = class(TCWSHelpPathProperty)
  protected
    function Choose(var APath: string): Boolean; override;
  end;

  /// <summary>Context menu of the viewer and the container.</summary>
  TCWSHelpComponentEditor = class(TDefaultEditor)
  public
    procedure ExecuteVerb(Index: Integer); override;
    function GetVerb(Index: Integer): string; override;
    function GetVerbCount: Integer; override;
  end;

/// <summary>Folder of the active project, for relative paths in the designer.</summary>
function ProjectFolder: string;
var
  LProject: IOTAProject;
begin
  Result := '';
  LProject := GetActiveProject;
  if LProject <> nil then
    Result := ExtractFilePath(LProject.FileName);
end;

function ChooseFile(var APath: string; const AFilter: string): Boolean;
var
  LDialog: TOpenDialog;
begin
  LDialog := TOpenDialog.Create(nil);
  try
    LDialog.Filter := AFilter + '|All files (*.*)|*.*';
    LDialog.Options := [ofHideReadOnly, ofPathMustExist, ofFileMustExist, ofEnableSizing];
    if FileExists(APath) then
    begin
      LDialog.InitialDir := ExtractFileDir(APath);
      LDialog.FileName := ExtractFileName(APath);
    end;
    Result := LDialog.Execute;
    if Result then
      APath := LDialog.FileName;
  finally
    LDialog.Free;
  end;
end;

function ChooseFolder(var APath: string): Boolean;
var
  LDialog: TFileOpenDialog;
begin
  LDialog := TFileOpenDialog.Create(nil);
  try
    LDialog.Options := [fdoPickFolders, fdoPathMustExist, fdoForceFileSystem];
    if DirectoryExists(APath) then
      LDialog.DefaultFolder := APath;
    Result := LDialog.Execute;
    if Result then
      APath := LDialog.FileName;
  finally
    LDialog.Free;
  end;
end;

{ TCWSHelpPathProperty }

function TCWSHelpPathProperty.GetAttributes: TPropertyAttributes;
begin
  Result := inherited GetAttributes + [paDialog];
end;

procedure TCWSHelpPathProperty.Edit;
var
  LPath: string;
begin
  LPath := CWSHelpResolvePath(GetStrValue, True);
  if Choose(LPath) then
    SetStrValue(LPath);
end;

function TCWSHelpFileNameProperty.Choose(var APath: string): Boolean;
begin
  Result := ChooseFile(APath, 'Markdown files (*.md;*.markdown)|*.md;*.markdown');
end;

function TCWSHelpFolderProperty.Choose(var APath: string): Boolean;
begin
  Result := ChooseFolder(APath);
end;

function TCWSHelpContentPathProperty.Choose(var APath: string): Boolean;
const
  IdFolder = 100;
  IdArchive = 101;
var
  LDialog: TTaskDialog;
  LButton: TTaskDialogBaseButtonItem;
  LChoice: Integer;
begin
  LDialog := TTaskDialog.Create(nil);
  try
    LDialog.Caption := 'ContentPath';
    LDialog.Title := 'Where is the help content?';
    LDialog.Text := 'It consists of Markdown files (*.md), usually with a help.json.';
    LDialog.Flags := [tfUseCommandLinks, tfAllowDialogCancellation];
    LDialog.CommonButtons := [tcbCancel];
    LButton := LDialog.Buttons.Add;
    LButton.Caption := 'In a folder';
    LButton.ModalResult := IdFolder;
    LButton := LDialog.Buttons.Add;
    LButton.Caption := 'In a .zip file';
    LButton.ModalResult := IdArchive;
    LChoice := mrCancel;
    if LDialog.Execute then
      LChoice := LDialog.ModalResult;
  finally
    LDialog.Free;
  end;
  case LChoice of
    IdFolder: Result := ChooseFolder(APath);
    IdArchive: Result := ChooseFile(APath, 'Help archives (*.zip)|*.zip');
  else
    Result := False;
  end;
end;

{ TCWSHelpComponentEditor }

procedure TCWSHelpComponentEditor.ExecuteVerb(Index: Integer);
begin
  // only the picture in the designer: the form is not modified
  if Component is TCWSHelpViewer then
    TCWSHelpViewer(Component).Reload
  else if Component is TCWSHelpContainer then
    TCWSHelpContainer(Component).Reload;
end;

function TCWSHelpComponentEditor.GetVerb(Index: Integer): string;
begin
  Result := 'Reload help';
end;

function TCWSHelpComponentEditor.GetVerbCount: Integer;
begin
  Result := 1;
end;

procedure RegisterHelpEditors;
begin
  RegisterPropertyEditor(TypeInfo(string), TCWSHelpViewer, 'FileName', TCWSHelpFileNameProperty);
  RegisterPropertyEditor(TypeInfo(string), TCWSHelpViewer, 'BaseDirectory', TCWSHelpFolderProperty);
  RegisterPropertyEditor(TypeInfo(string), TCWSHelpContainer, 'ContentPath', TCWSHelpContentPathProperty);
  RegisterPropertyEditor(TypeInfo(string), TCWSHelpContainer, 'ContentFolder', TCWSHelpContentPathProperty);
  RegisterPropertyEditor(TypeInfo(string), TCWSHelpManager, 'ContentPath', TCWSHelpContentPathProperty);
  RegisterComponentEditor(TCWSHelpViewer, TCWSHelpComponentEditor);
  RegisterComponentEditor(TCWSHelpContainer, TCWSHelpComponentEditor);
end;
