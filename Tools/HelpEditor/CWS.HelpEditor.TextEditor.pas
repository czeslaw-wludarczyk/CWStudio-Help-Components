unit CWS.HelpEditor.TextEditor;

{ Plain text editor made of the memo of the CWStudio FMX Components Library. It
  adds what the memo does not have:

    a monospaced font (the memo takes its font from its style)
    redo by Ctrl+Y, and undo steps that belong to the text that is loaded: the
      undo list of the FMX memo survives a new text and has no public Clear
    changes from code as one undoable step

  Texts use LF line ends; a line end counts as one character, so positions match
  those of the text. The FMX memo counts CR LF as two. }

interface

uses
  System.Classes, System.Types, System.UITypes, System.Generics.Collections, FMX.Types,
  CWSFMX.WinUI.Memo,
  CWS.HelpEditor.Markdown;

type
  /// <summary>Tab (Shift+Tab): AOutdent.</summary>
  TCWSHelpTabEvent = procedure(Sender: TObject; AOutdent: Boolean) of object;

  TCWSHelpTextEditor = class(TCWSFMXMemo)
  private type
    TStep = record
      Start: Integer;
      OldText: string;
      NewText: string;
      /// Selection before and after the change.
      OldSelStart: Integer;
      OldSelLength: Integer;
      NewSelStart: Integer;
      NewSelLength: Integer;
      /// Changes of the same key belong together.
      Key: Integer;
      IsTyping: Boolean;
    end;
  private
    FPlain: string;
    FUndo: TList<TStep>;
    FRedo: TList<TStep>;
    FKey: Integer;
    FSelStart: Integer;
    FSelLength: Integer;
    FUpdating: Boolean;
    FOnTextChange: TNotifyEvent;
    FOnTab: TCWSHelpTabEvent;
    class function StepBetween(const AOld, ANew: string): TStep; static;
    function ReadPlain: string;
    function MemoPosition(APosition: Integer): Integer;
    function PlainPosition(APosition: Integer): Integer;
    procedure ReplaceRange(AStart, ACount: Integer; const AText: string);
    procedure AddStep(const AStep: TStep);
    procedure Changed;
    function GetWrap: Boolean;
    procedure SetWrap(AValue: Boolean);
  protected
    procedure DoChangeTracking; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Replaces the text and forgets the undo steps. False when the
    /// control cannot hold it exactly (special characters).</summary>
    function LoadText(const AText: string): Boolean;
    /// <summary>One undoable step.</summary>
    procedure ApplyEdit(const AEdit: TCWSHelpTextEdit);
    procedure GetSelection(out AStart, ALength: Integer);
    procedure Select(AStart, ALength: Integer);
    /// <summary>Line and column of the caret, both from 1.</summary>
    procedure GetCaret(out ALine, AColumn: Integer);
    procedure Undo;
    procedure Redo;
    function CanUndo: Boolean;
    function CanRedo: Boolean;
    procedure Cut;
    procedure Copy;
    procedure Paste;
    /// <summary>Handles the keys that the memo does not know or does another way.</summary>
    procedure HandleKey(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    /// <summary>Tab never reaches a control: the form passes it on.</summary>
    procedure HandleTab(AOutdent: Boolean);
    /// <summary>The text with LF line ends.</summary>
    property Plain: string read FPlain;
    property Wrap: Boolean read GetWrap write SetWrap;
    /// <summary>The user or an edit changed the text (not LoadText).</summary>
    property OnTextChange: TNotifyEvent read FOnTextChange write FOnTextChange;
    property OnTab: TCWSHelpTabEvent read FOnTab write FOnTab;
  end;

implementation

uses
  System.SysUtils, System.Math, System.Character, FMX.Text;

const
  EditorFont = 'Consolas';
  EditorFontSize = 14;
  MaxSteps = 1000;

constructor TCWSHelpTextEditor.Create(AOwner: TComponent);
begin
  inherited;
  FUndo := TList<TStep>.Create;
  FRedo := TList<TStep>.Create;
  Memo.StyledSettings := Memo.StyledSettings - [TStyledSetting.Family, TStyledSetting.Size];
  Memo.TextSettings.Font.Family := EditorFont;
  Memo.TextSettings.Font.Size := EditorFontSize;
  Memo.HideSelectionOnExit := False;
  OnKeyDown := HandleKey;
end;

destructor TCWSHelpTextEditor.Destroy;
begin
  FRedo.Free;
  FUndo.Free;
  inherited;
end;

function TCWSHelpTextEditor.GetWrap: Boolean;
begin
  Result := WordWrap;
end;

procedure TCWSHelpTextEditor.SetWrap(AValue: Boolean);
begin
  FUpdating := True;
  try
    WordWrap := AValue;
  finally
    FUpdating := False;
  end;
end;

{ Positions: the memo has two characters for a line end }

function TCWSHelpTextEditor.ReadPlain: string;
begin
  Result := Text.Replace(sLineBreak, #10);
end;

function TCWSHelpTextEditor.MemoPosition(APosition: Integer): Integer;
var
  LIndex: Integer;
begin
  Result := APosition;
  for LIndex := 1 to Min(APosition, FPlain.Length) do
    if FPlain[LIndex] = #10 then
      Inc(Result, Length(sLineBreak) - 1);
end;

function TCWSHelpTextEditor.PlainPosition(APosition: Integer): Integer;
begin
  Result := 0;
  while (APosition > 0) and (Result < FPlain.Length) do
  begin
    Inc(Result);
    if FPlain[Result] = #10 then
      Dec(APosition, Length(sLineBreak))
    else
      Dec(APosition);
  end;
end;

procedure TCWSHelpTextEditor.GetSelection(out AStart, ALength: Integer);
var
  LStart, LLength: Integer;
begin
  LLength := SelLength;
  if LLength > 0 then
    LStart := SelStart
  else
    LStart := Memo.PosToTextPos(Memo.CaretPosition);
  AStart := PlainPosition(LStart);
  ALength := PlainPosition(LStart + LLength) - AStart;
end;

procedure TCWSHelpTextEditor.Select(AStart, ALength: Integer);
var
  LStart: Integer;
begin
  AStart := EnsureRange(AStart, 0, FPlain.Length);
  ALength := EnsureRange(ALength, 0, FPlain.Length - AStart);
  LStart := MemoPosition(AStart);
  // the caret first: it brings the place into view
  Memo.CaretPosition := Memo.TextPosToPos(LStart);
  SelStart := LStart;
  SelLength := MemoPosition(AStart + ALength) - LStart;
end;

procedure TCWSHelpTextEditor.GetCaret(out ALine, AColumn: Integer);
begin
  ALine := Max(0, Memo.CaretPosition.Line) + 1;
  AColumn := Max(0, Memo.CaretPosition.Pos) + 1;
end;

{ Changes }

function TCWSHelpTextEditor.LoadText(const AText: string): Boolean;
begin
  FUpdating := True;
  try
    Text := AText.Replace(#10, sLineBreak);
    FPlain := AText;
    Select(0, 0);
    Memo.ViewportPosition := TPointF.Zero;
  finally
    FUpdating := False;
  end;
  FUndo.Clear;
  FRedo.Clear;
  Result := ReadPlain = AText;
  FPlain := ReadPlain;
end;

/// <summary>Unlike Split it keeps the empty line behind a line end at the end.</summary>
function SplitLines(const AText: string): TArray<string>;
var
  LStart, LEnd: Integer;
begin
  Result := nil;
  LStart := 0;
  repeat
    LEnd := AText.IndexOf(#10, LStart);
    if LEnd < 0 then
      LEnd := AText.Length;
    Result := Result + [AText.Substring(LStart, LEnd - LStart)];
    LStart := LEnd + 1;
  until LEnd >= AText.Length;
end;

/// <summary>Replaces text without an undo step; works on whole lines.</summary>
procedure TCWSHelpTextEditor.ReplaceRange(AStart, ACount: Integer; const AText: string);
var
  LFirst, LLast: TCaretPosition;
  LPart: string;
  LParts: TArray<string>;
  LIndex, LOldCount: Integer;
begin
  FUpdating := True;
  try
    LFirst := Memo.TextPosToPos(MemoPosition(AStart));
    LLast := Memo.TextPosToPos(MemoPosition(AStart + ACount));
    FPlain := FPlain.Remove(AStart, ACount).Insert(AStart, AText);
    if Lines.Count = 0 then
      LPart := AText
    else
      LPart := Lines[LFirst.Line].Substring(0, LFirst.Pos) + AText +
        Lines[LLast.Line].Substring(LLast.Pos);
    LParts := SplitLines(LPart);
    LOldCount := 0;
    if Lines.Count > 0 then
      LOldCount := LLast.Line - LFirst.Line + 1
    else
      LFirst := TCaretPosition.Zero;
    Lines.BeginUpdate;
    try
      for LIndex := 0 to Min(LOldCount, Length(LParts)) - 1 do
        if Lines[LFirst.Line + LIndex] <> LParts[LIndex] then
          Lines[LFirst.Line + LIndex] := LParts[LIndex];
      for LIndex := LOldCount - 1 downto Length(LParts) do
        Lines.Delete(LFirst.Line + LIndex);
      for LIndex := LOldCount to High(LParts) do
        Lines.Insert(LFirst.Line + LIndex, LParts[LIndex]);
    finally
      Lines.EndUpdate;
    end;
    Assert(ReadPlain = FPlain);
  finally
    FUpdating := False;
  end;
end;

/// <summary>The part of the text that is different.</summary>
class function TCWSHelpTextEditor.StepBetween(const AOld, ANew: string): TStep;
var
  LStart, LEnd, LMax: Integer;
begin
  Result := Default(TStep);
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

procedure TCWSHelpTextEditor.AddStep(const AStep: TStep);
begin
  FRedo.Clear;
  FUndo.Add(AStep);
  if FUndo.Count > MaxSteps then
    FUndo.Delete(0);
end;

/// <summary>The memo changed its text itself: typing, Delete, cut, paste.</summary>
procedure TCWSHelpTextEditor.DoChangeTracking;
var
  LNew, LBase: string;
  LStep, LLast, LSum: TStep;
  LJoin: Boolean;
begin
  inherited;
  if FUpdating then
    Exit;
  LNew := ReadPlain;
  if LNew = FPlain then
    Exit;
  LStep := StepBetween(FPlain, LNew);
  LStep.OldSelStart := FSelStart;
  LStep.OldSelLength := FSelLength;
  LStep.NewSelStart := LStep.Start + LStep.NewText.Length;
  LStep.Key := FKey;
  LStep.IsTyping := (LStep.NewText.Length <= 2) and (LStep.NewText <> #10) and
    (LStep.OldText.Length <= 2) and (LStep.OldText <> #10);
  LJoin := False;
  if (FUndo.Count > 0) and (FRedo.Count = 0) then
  begin
    LLast := FUndo.Last;
    LJoin := LLast.Key = FKey;
    if not LJoin and LStep.IsTyping and LLast.IsTyping then
      if LStep.OldText = '' then
        // letters go to the word before them
        LJoin := (LLast.NewText <> '') and (LStep.Start = LLast.Start + LLast.NewText.Length) and
          (LStep.NewText[1].IsWhiteSpace or
          not LLast.NewText[LLast.NewText.Length].IsWhiteSpace)
      else if (LStep.NewText = '') and (LLast.NewText = '') then
        // Backspace or Delete again
        LJoin := (LStep.Start + LStep.OldText.Length = LLast.Start) or
          (LStep.Start = LLast.Start);
  end;
  if LJoin then
  begin
    LBase := FPlain.Remove(LLast.Start, LLast.NewText.Length).Insert(LLast.Start,
      LLast.OldText);
    LSum := StepBetween(LBase, LNew);
    LSum.OldSelStart := LLast.OldSelStart;
    LSum.OldSelLength := LLast.OldSelLength;
    LSum.NewSelStart := LStep.NewSelStart;
    LSum.Key := FKey;
    LSum.IsTyping := LStep.IsTyping;
    FUndo.Delete(FUndo.Count - 1);
    if (LSum.OldText <> '') or (LSum.NewText <> '') then
      AddStep(LSum);
  end
  else
    AddStep(LStep);
  FPlain := LNew;
  Changed;
end;

procedure TCWSHelpTextEditor.Changed;
begin
  if Assigned(FOnTextChange) then
    FOnTextChange(Self);
end;

procedure TCWSHelpTextEditor.ApplyEdit(const AEdit: TCWSHelpTextEdit);
var
  LStep: TStep;
begin
  LStep := Default(TStep);
  LStep.Start := AEdit.Start;
  LStep.OldText := FPlain.Substring(AEdit.Start, AEdit.Count);
  LStep.NewText := AEdit.NewText;
  GetSelection(LStep.OldSelStart, LStep.OldSelLength);
  LStep.NewSelStart := AEdit.SelStart;
  LStep.NewSelLength := AEdit.SelLength;
  Inc(FKey);
  LStep.Key := -1;
  if LStep.OldText <> LStep.NewText then
  begin
    ReplaceRange(AEdit.Start, AEdit.Count, AEdit.NewText);
    AddStep(LStep);
  end;
  Select(AEdit.SelStart, AEdit.SelLength);
  if LStep.OldText <> LStep.NewText then
    Changed;
end;

procedure TCWSHelpTextEditor.Undo;
var
  LStep: TStep;
begin
  if not CanUndo then
    Exit;
  LStep := FUndo.ExtractAt(FUndo.Count - 1);
  LStep.Key := -1; // nothing joins it any more
  LStep.IsTyping := False;
  ReplaceRange(LStep.Start, LStep.NewText.Length, LStep.OldText);
  FRedo.Add(LStep);
  Select(LStep.OldSelStart, LStep.OldSelLength);
  Changed;
end;

procedure TCWSHelpTextEditor.Redo;
var
  LStep: TStep;
begin
  if not CanRedo then
    Exit;
  LStep := FRedo.ExtractAt(FRedo.Count - 1);
  ReplaceRange(LStep.Start, LStep.OldText.Length, LStep.NewText);
  FUndo.Add(LStep);
  Select(LStep.NewSelStart, LStep.NewSelLength);
  Changed;
end;

function TCWSHelpTextEditor.CanUndo: Boolean;
begin
  Result := not ReadOnly and (FUndo.Count > 0);
end;

function TCWSHelpTextEditor.CanRedo: Boolean;
begin
  Result := not ReadOnly and (FRedo.Count > 0);
end;

procedure TCWSHelpTextEditor.Cut;
begin
  if ReadOnly then
    Exit;
  Inc(FKey);
  GetSelection(FSelStart, FSelLength);
  Memo.CutToClipboard;
end;

procedure TCWSHelpTextEditor.Copy;
begin
  Memo.CopyToClipboard;
end;

procedure TCWSHelpTextEditor.Paste;
begin
  if ReadOnly then
    Exit;
  Inc(FKey);
  GetSelection(FSelStart, FSelLength);
  Memo.PasteFromClipboard;
end;

procedure TCWSHelpTextEditor.HandleKey(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
var
  LDone: Boolean;
begin
  Inc(FKey);
  GetSelection(FSelStart, FSelLength);
  LDone := False;
  if (ssCtrl in Shift) and not (ssAlt in Shift) then
  begin
    LDone := True;
    case Key of
      vkZ:
        if ssShift in Shift then
          Redo
        else
          Undo;
      vkY: Redo;
    else
      LDone := False;
      // the memo would insert the control character
      if KeyChar < ' ' then
        KeyChar := #0;
    end;
  end
  else if (Shift = [ssAlt]) and (Key = vkBack) then
  begin
    LDone := True;
    Undo;
  end;
  if LDone then
  begin
    Key := 0;
    KeyChar := #0;
  end;
end;

procedure TCWSHelpTextEditor.HandleTab(AOutdent: Boolean);
begin
  if Assigned(FOnTab) and not ReadOnly then
    FOnTab(Self, AOutdent);
end;

end.
