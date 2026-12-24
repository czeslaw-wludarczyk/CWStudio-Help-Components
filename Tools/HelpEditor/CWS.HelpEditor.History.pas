unit CWS.HelpEditor.History;

{ Undo and redo steps of one text. The history belongs to the text buffer of a
  topic, not to the control that shows it: it survives when another topic is shown,
  and changes of a text that is not shown are steps too. Positions count a line end
  as one character. No UI. }

interface

uses
  System.Generics.Collections;

type
  /// <summary>Replaces OldText at Start (from 0) by NewText.</summary>
  TCWSHelpTextStep = record
    Start: Integer;
    OldText: string;
    NewText: string;
    /// Selection before and after the change.
    OldSelStart: Integer;
    OldSelLength: Integer;
    NewSelStart: Integer;
    NewSelLength: Integer;
    /// The input that made the change; -1 = nothing joins the step.
    Key: Integer;
    IsTyping: Boolean;
    /// Milliseconds of any clock.
    Time: UInt64;
    /// <summary>The part of the two texts that is different.</summary>
    class function Between(const AOld, ANew: string): TCWSHelpTextStep; static;
    /// <summary>Between cannot know which of two equal letters is the new one: moves the
    /// step towards ATarget as long as it means the same. AOld and
    /// ANew are the texts of Between.</summary>
    procedure MoveTo(ATarget: Integer; const AOld, ANew: string);
    function Size: Integer;
  end;

  TCWSHelpTextHistory = class
  private
    FUndo: TList<TCWSHelpTextStep>;
    FRedo: TList<TCWSHelpTextStep>;
    /// Characters in FUndo and FRedo.
    FSize: Int64;
    FMaxSize: Int64;
    procedure Push(const AStep: TCWSHelpTextStep);
    procedure DropRedo;
    function TryJoinTyping(var ALast: TCWSHelpTextStep; const AStep: TCWSHelpTextStep): Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    /// <summary>A step of its own. Forgets the redo steps, and the oldest steps when
    /// there are too many or they need too much memory.</summary>
    procedure Add(const AStep: TCWSHelpTextStep);
    /// <summary>The user changed AOld to a new text (AStep = the difference). Letters of
    /// a word, repeated Backspace or Delete, and all changes of the same key are one
    /// step; a pause starts a new one.</summary>
    procedure AddInput(const AOld: string; const AStep: TCWSHelpTextStep);
    function CanUndo: Boolean;
    function CanRedo: Boolean;
    /// <summary>The step to take back; it moves to the redo steps.</summary>
    function TakeUndo: TCWSHelpTextStep;
    /// <summary>The step to do again; it moves to the undo steps.</summary>
    function TakeRedo: TCWSHelpTextStep;
    function UndoCount: Integer;
    property Size: Int64 read FSize;
    /// <summary>Characters of all steps; the last step is always kept.</summary>
    property MaxSize: Int64 read FMaxSize write FMaxSize;
  end;

implementation

uses
  System.Math, System.SysUtils, System.Character;

const
  MaxSteps = 1000;
  DefaultMaxSize = 4 * 1024 * 1024;
  PauseTime = 1500;

{ TCWSHelpTextStep }

class function TCWSHelpTextStep.Between(const AOld, ANew: string): TCWSHelpTextStep;
var
  LStart, LEnd, LMax: Integer;
begin
  Result := Default(TCWSHelpTextStep);
  LMax := Min(AOld.Length, ANew.Length);
  LStart := 0;
  while (LStart < LMax) and (AOld[LStart + 1] = ANew[LStart + 1]) do
    Inc(LStart);
  LEnd := 0;
  while (LEnd < LMax - LStart) and (AOld[AOld.Length - LEnd] = ANew[ANew.Length - LEnd]) do
    Inc(LEnd);
  Result.Start := LStart;
  Result.OldText := AOld.Substring(LStart, AOld.Length - LStart - LEnd);
  Result.NewText := ANew.Substring(LStart, ANew.Length - LStart - LEnd);
end;

procedure TCWSHelpTextStep.MoveTo(ATarget: Integer; const AOld, ANew: string);

  procedure Move(const AText: string; var APart: string);
  var
    LLength: Integer;
  begin
    LLength := APart.Length;
    while (Start > ATarget) and (AText[Start] = AText[Start + LLength]) do
      Dec(Start);
    APart := AText.Substring(Start, LLength);
  end;

begin
  if OldText = '' then
    Move(ANew, NewText)
  else if NewText = '' then
    Move(AOld, OldText);
end;

function TCWSHelpTextStep.Size: Integer;
begin
  Result := OldText.Length + NewText.Length;
end;

{ TCWSHelpTextHistory }

constructor TCWSHelpTextHistory.Create;
begin
  inherited;
  FUndo := TList<TCWSHelpTextStep>.Create;
  FRedo := TList<TCWSHelpTextStep>.Create;
  FMaxSize := DefaultMaxSize;
end;

destructor TCWSHelpTextHistory.Destroy;
begin
  FRedo.Free;
  FUndo.Free;
  inherited;
end;

procedure TCWSHelpTextHistory.Clear;
begin
  FUndo.Clear;
  FRedo.Clear;
  FSize := 0;
end;

procedure TCWSHelpTextHistory.DropRedo;
var
  LStep: TCWSHelpTextStep;
begin
  for LStep in FRedo do
    Dec(FSize, LStep.Size);
  FRedo.Clear;
end;

procedure TCWSHelpTextHistory.Push(const AStep: TCWSHelpTextStep);
var
  LCount: Integer;
begin
  FUndo.Add(AStep);
  Inc(FSize, AStep.Size);
  LCount := 0;
  while (LCount < FUndo.Count - 1) and
    ((FUndo.Count - LCount > MaxSteps) or (FSize > FMaxSize)) do
  begin
    Dec(FSize, FUndo[LCount].Size);
    Inc(LCount);
  end;
  FUndo.DeleteRange(0, LCount);
end;

procedure TCWSHelpTextHistory.Add(const AStep: TCWSHelpTextStep);
begin
  DropRedo;
  if AStep.Size > 0 then
    Push(AStep);
end;

function TCWSHelpTextHistory.TryJoinTyping(var ALast: TCWSHelpTextStep;
  const AStep: TCWSHelpTextStep): Boolean;
begin
  Result := False;
  if not AStep.IsTyping or not ALast.IsTyping or (ALast.Key < 0) or
    (AStep.Time - ALast.Time > PauseTime) then
    Exit;
  if AStep.OldText = '' then
  begin
    // letters go to the word before them, spaces too
    Result := (ALast.NewText <> '') and
      (AStep.Start = ALast.Start + ALast.NewText.Length) and
      (AStep.NewText[1].IsWhiteSpace or
      not ALast.NewText[ALast.NewText.Length].IsWhiteSpace);
    if Result then
      ALast.NewText := ALast.NewText + AStep.NewText;
  end
  else if (AStep.NewText = '') and (ALast.NewText = '') then
  begin
    Result := True;
    if AStep.Start + AStep.OldText.Length = ALast.Start then // Backspace
    begin
      ALast.OldText := AStep.OldText + ALast.OldText;
      ALast.Start := AStep.Start;
    end
    else if AStep.Start = ALast.Start then // Delete
      ALast.OldText := ALast.OldText + AStep.OldText
    else
      Result := False;
  end;
end;

procedure TCWSHelpTextHistory.AddInput(const AOld: string; const AStep: TCWSHelpTextStep);
var
  LLast, LJoined: TCWSHelpTextStep;
  LBase, LNew: string;
begin
  if (FUndo.Count = 0) or (FRedo.Count > 0) then
  begin
    Add(AStep);
    Exit;
  end;
  LLast := FUndo.Last;
  LJoined := LLast;
  if (AStep.Key >= 0) and (LLast.Key = AStep.Key) then
  begin
    // one key, two changes: the selection goes, then the letter comes
    LBase := AOld.Remove(LLast.Start, LLast.NewText.Length).Insert(LLast.Start, LLast.OldText);
    LNew := AOld.Remove(AStep.Start, AStep.OldText.Length).Insert(AStep.Start, AStep.NewText);
    LJoined := TCWSHelpTextStep.Between(LBase, LNew);
    LJoined.OldSelStart := LLast.OldSelStart;
    LJoined.OldSelLength := LLast.OldSelLength;
    LJoined.IsTyping := AStep.IsTyping;
  end
  else if not TryJoinTyping(LJoined, AStep) then
  begin
    Add(AStep);
    Exit;
  end;
  LJoined.NewSelStart := AStep.NewSelStart;
  LJoined.NewSelLength := AStep.NewSelLength;
  LJoined.Key := AStep.Key;
  LJoined.Time := AStep.Time;
  FUndo.Delete(FUndo.Count - 1);
  Dec(FSize, LLast.Size);
  Add(LJoined);
end;

function TCWSHelpTextHistory.CanUndo: Boolean;
begin
  Result := FUndo.Count > 0;
end;

function TCWSHelpTextHistory.CanRedo: Boolean;
begin
  Result := FRedo.Count > 0;
end;

function TCWSHelpTextHistory.UndoCount: Integer;
begin
  Result := FUndo.Count;
end;

function TCWSHelpTextHistory.TakeUndo: TCWSHelpTextStep;
begin
  Result := FUndo.ExtractAt(FUndo.Count - 1);
  Result.Key := -1; // nothing joins it any more
  FRedo.Add(Result);
end;

function TCWSHelpTextHistory.TakeRedo: TCWSHelpTextStep;
begin
  Result := FRedo.ExtractAt(FRedo.Count - 1);
  FUndo.Add(Result);
end;

end.
