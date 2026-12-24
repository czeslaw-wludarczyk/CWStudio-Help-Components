unit CWS.Help.Demo.TreeOptions;

{ Options of the contents tree for the demos (VCL and FMX): command line switches
  and the entries of the "Tree options" menu. The options are found by name, so
  every published property of TCWSHelpTreeOptions can be set.

    -tree=<name>:<value>,...       tree options from the start, for example
                                   -tree=ShowHeadings:0,RowHeight:40
    -treelater=<name>:<value>,...  the same at run time, one after another every
                                   500 ms, the first one after 1.5 s

  Values: 0 / 1 or a number. }

interface

uses
  System.SysUtils, System.Classes, System.TypInfo,
  CWS.Help.Core.Viewer;

type
  /// <summary>A menu entry: checked while the option has the value Checked, and a
  /// click sets the other value.</summary>
  TTreeMenuEntry = record
    Caption: string;
    Name: string;
    Checked: Integer;
    Unchecked: Integer;
    function IsChecked(AOptions: TCWSHelpTreeOptions): Boolean;
    procedure Toggle(AOptions: TCWSHelpTreeOptions);
  end;

const
  /// <summary>An entry without a name is a separator.</summary>
  TreeMenuEntries: array[0..13] of TTreeMenuEntry = (
    (Caption: 'Headings of the topic'; Name: 'ShowHeadings'; Checked: 1; Unchecked: 0),
    (Caption: 'From level 1'; Name: 'HeadingMinLevel'; Checked: 1; Unchecked: 2),
    (Caption: 'Up to level 6'; Name: 'HeadingMaxLevel'; Checked: 6; Unchecked: 3),
    (Caption: '-'),
    (Caption: 'Whole tree open'; Name: 'ExpandOnLoad'; Checked: 1; Unchecked: 0),
    (Caption: 'Open the current topic'; Name: 'ExpandCurrent'; Checked: 1; Unchecked: 0),
    (Caption: 'Expand buttons'; Name: 'ShowExpandButtons'; Checked: 1; Unchecked: 0),
    (Caption: 'Click opens / closes groups'; Name: 'ExpandGroupOnClick'; Checked: 1; Unchecked: 0),
    (Caption: 'Follow the navigation'; Name: 'SyncSelection'; Checked: 1; Unchecked: 0),
    (Caption: 'Highlight under the pointer'; Name: 'HotTrack'; Checked: 1; Unchecked: 0),
    (Caption: 'Hints for cut-off texts'; Name: 'ShowHints'; Checked: 1; Unchecked: 0),
    (Caption: '-'),
    (Caption: 'Indent 36'; Name: 'Indent'; Checked: 36; Unchecked: 0),
    (Caption: 'Row height 44'; Name: 'RowHeight'; Checked: 44; Unchecked: 0));

/// <summary>Applies the switches of the command line to AOptions. ATimer is a new TTimer
/// (VCL or FMX) for -treelater, owned by the form.</summary>
procedure ApplyTreeSwitches(AOptions: TCWSHelpTreeOptions; ATimer: TComponent);

implementation

type
  /// <summary>The -treelater changes, one at each tick of the timer that owns it.</summary>
  TTreeSteps = class(TComponent)
  strict private
    FTimer: TComponent;
    FOptions: TCWSHelpTreeOptions;
    FSteps: TArray<string>;
    FNext: Integer;
    procedure Tick(Sender: TObject);
  public
    constructor Create(ATimer: TComponent; AOptions: TCWSHelpTreeOptions;
      const ASteps: TArray<string>); reintroduce;
  end;

function TTreeMenuEntry.IsChecked(AOptions: TCWSHelpTreeOptions): Boolean;
begin
  Result := (Name <> '') and (GetOrdProp(AOptions, Name) = Checked);
end;

procedure TTreeMenuEntry.Toggle(AOptions: TCWSHelpTreeOptions);
begin
  if IsChecked(AOptions) then
    SetOrdProp(AOptions, Name, Unchecked)
  else
    SetOrdProp(AOptions, Name, Checked);
end;

function SwitchList(const AName: string): TArray<string>;
var
  LIndex: Integer;
begin
  Result := nil;
  for LIndex := 1 to ParamCount do
    if ParamStr(LIndex).StartsWith('-' + AName + '=', True) then
      Exit(ParamStr(LIndex).Substring(AName.Length + 2).Split([',']));
end;

procedure SetOption(AOptions: TCWSHelpTreeOptions; const AText: string);
var
  LParts: TArray<string>;
begin
  LParts := AText.Split([':']);
  if (Length(LParts) = 2) and IsPublishedProp(AOptions, LParts[0]) then
    SetOrdProp(AOptions, LParts[0], StrToIntDef(LParts[1], 0));
end;

constructor TTreeSteps.Create(ATimer: TComponent; AOptions: TCWSHelpTreeOptions;
  const ASteps: TArray<string>);
var
  LMethod: TNotifyEvent;
begin
  inherited Create(ATimer);
  FTimer := ATimer;
  FOptions := AOptions;
  FSteps := ASteps;
  LMethod := Tick;
  SetOrdProp(FTimer, 'Interval', 1500);
  SetMethodProp(FTimer, 'OnTimer', TMethod(LMethod));
end;

procedure TTreeSteps.Tick(Sender: TObject);
begin
  if FNext < Length(FSteps) then
  begin
    SetOrdProp(FTimer, 'Interval', 500);
    SetOption(FOptions, FSteps[FNext]);
    Inc(FNext);
  end
  else
    SetOrdProp(FTimer, 'Enabled', Ord(False));
end;

procedure ApplyTreeSwitches(AOptions: TCWSHelpTreeOptions; ATimer: TComponent);
var
  LText: string;
begin
  AOptions.BeginUpdate;
  try
    for LText in SwitchList('tree') do
      SetOption(AOptions, LText);
  finally
    AOptions.EndUpdate;
  end;
  TTreeSteps.Create(ATimer, AOptions, SwitchList('treelater'));
end;

end.
