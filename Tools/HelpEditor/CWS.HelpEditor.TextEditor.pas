unit CWS.HelpEditor.TextEditor;

{ Plain text editor made of the memo of the CWStudio FMX Components Library. It
  adds what the memo does not have:

    a monospaced font (the memo takes its font from its style)
    redo by Ctrl+Y, and undo steps in a TCWSHelpTextHistory that comes with the text:
      the undo list of the FMX memo has no public interface and is never used
    changes from code as one undoable step

  Texts use LF line ends; a line end counts as one character, so positions match
  those of the text. The FMX memo counts CR LF as two. }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types,
  CWSFMX.WinUI.Memo,
  CWS.HelpEditor.Markdown, CWS.HelpEditor.History;

type
  /// <summary>Tab (Shift+Tab): AOutdent.</summary>
  TCWSHelpTabEvent = procedure(Sender: TObject; AOutdent: Boolean) of object;

  TCWSHelpTextEditor = class(TCWSFMXMemo)
  private
    FPlain: string;
    FHistory: TCWSHelpTextHistory;
    /// Number of the input that is handled now, and its Windows message.
    FKey: Integer;
    FKeyTime: Integer;
    FIsKey: Boolean;
    /// The last key was a letter, Backspace or Delete.
    FIsTypingKey: Boolean;
    FSelStart: Integer;
    FSelLength: Integer;
    FUpdating: Boolean;
    FOnTextChange: TNotifyEvent;
    FOnTab: TCWSHelpTabEvent;
    function ReadPlain: string;
    function MemoPosition(APosition: Integer): Integer;
    function PlainPosition(APosition: Integer): Integer;
    procedure ReplaceRange(AStart, ACount: Integer; const AText: string);
    procedure BeginInput;
    procedure ApplyStep(const AStep: TCWSHelpTextStep; ABack: Boolean);
    procedure Changed;
    function GetWrap: Boolean;
    procedure SetWrap(AValue: Boolean);
    function GetScroll: TPointF;
    procedure SetScroll(const AValue: TPointF);
  protected
    procedure DoChangeTracking; override;
  public
    constructor Create(AOwner: TComponent); override;
    /// <summary>Shows another text. AHistory are its undo steps (nil = none); the
    /// caller owns them. False when the control cannot hold the text exactly (special
    /// characters).</summary>
    function LoadText(const AText: string; AHistory: TCWSHelpTextHistory): Boolean;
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
    /// <summary>Place that is in view.</summary>
    property Scroll: TPointF read GetScroll write SetScroll;
    property Wrap: Boolean read GetWrap write SetWrap;
    /// <summary>Steps of the text; set it to nil before they are freed.</summary>
    property History: TCWSHelpTextHistory read FHistory write FHistory;
    /// <summary>The user or an edit changed the text (not LoadText).</summary>
    property OnTextChange: TNotifyEvent read FOnTextChange write FOnTextChange;
    property OnTab: TCWSHelpTabEvent read FOnTab write FOnTab;
  end;

implementation

uses
  Winapi.Windows, System.SysUtils, System.Math, FMX.Text;

const
  EditorFont = 'Consolas';
  EditorFontSize = 14;

constructor TCWSHelpTextEditor.Create(AOwner: TComponent);
begin
  inherited;
  Memo.StyledSettings := Memo.StyledSettings - [TStyledSetting.Family, TStyledSetting.Size];
  Memo.TextSettings.Font.Family := EditorFont;
  Memo.TextSettings.Font.Size := EditorFontSize;
  Memo.HideSelectionOnExit := False;
  OnKeyDown := HandleKey;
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

function TCWSHelpTextEditor.GetScroll: TPointF;
begin
  Result := Memo.ViewportPosition;
end;

procedure TCWSHelpTextEditor.SetScroll(const AValue: TPointF);
begin
  Memo.ViewportPosition := AValue;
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

function TCWSHelpTextEditor.LoadText(const AText: string;
  AHistory: TCWSHelpTextHistory): Boolean;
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
  FHistory := AHistory;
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

/// <summary>Everything that changes until the next call is one step.</summary>
procedure TCWSHelpTextEditor.BeginInput;
begin
  Inc(FKey);
  FKeyTime := GetMessageTime;
  FIsKey := True;
  FIsTypingKey := False;
  GetSelection(FSelStart, FSelLength);
end;

/// <summary>The memo changed its text itself: typing, Delete, cut, paste, an input
/// method.</summary>
procedure TCWSHelpTextEditor.DoChangeTracking;
var
  LNew: string;
  LStep: TCWSHelpTextStep;
begin
  inherited;
  if FUpdating then
    Exit;
  LNew := ReadPlain;
  if LNew = FPlain then
    Exit;
  LStep := TCWSHelpTextStep.Between(FPlain, LNew);
  if FKeyTime <> GetMessageTime then
  begin
    // no key of ours: another message made the change
    Inc(FKey);
    FKeyTime := GetMessageTime;
    FIsKey := False;
  end;
  if FIsKey then
    LStep.MoveTo(FSelStart, FPlain, LNew);
  LStep.OldSelStart := FSelStart;
  LStep.OldSelLength := FSelLength;
  if not FIsKey then
  begin
    LStep.OldSelStart := LStep.Start;
    LStep.OldSelLength := LStep.OldText.Length;
  end;
  LStep.NewSelStart := LStep.Start + LStep.NewText.Length;
  LStep.Key := FKey;
  LStep.Time := GetTickCount64;
  // the memo collects letters that are typed very fast; two characters are one of an
  // input method
  LStep.IsTyping := (FIsTypingKey or (LStep.Size <= 2)) and
    not LStep.NewText.Contains(#10) and not LStep.OldText.Contains(#10);
  if FHistory <> nil then
    FHistory.AddInput(FPlain, LStep);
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
  LStep: TCWSHelpTextStep;
begin
  LStep := Default(TCWSHelpTextStep);
  LStep.Key := -1;
  LStep.Start := AEdit.Start;
  LStep.OldText := FPlain.Substring(AEdit.Start, AEdit.Count);
  LStep.NewText := AEdit.NewText;
  GetSelection(LStep.OldSelStart, LStep.OldSelLength);
  LStep.NewSelStart := AEdit.SelStart;
  LStep.NewSelLength := AEdit.SelLength;
  if LStep.OldText <> LStep.NewText then
  begin
    ReplaceRange(AEdit.Start, AEdit.Count, AEdit.NewText);
    if FHistory <> nil then
      FHistory.Add(LStep);
  end;
  Select(AEdit.SelStart, AEdit.SelLength);
  if LStep.OldText <> LStep.NewText then
    Changed;
end;

procedure TCWSHelpTextEditor.ApplyStep(const AStep: TCWSHelpTextStep; ABack: Boolean);
begin
  if ABack then
  begin
    ReplaceRange(AStep.Start, AStep.NewText.Length, AStep.OldText);
    Select(AStep.OldSelStart, AStep.OldSelLength);
  end
  else
  begin
    ReplaceRange(AStep.Start, AStep.OldText.Length, AStep.NewText);
    Select(AStep.NewSelStart, AStep.NewSelLength);
  end;
  Changed;
end;

procedure TCWSHelpTextEditor.Undo;
begin
  if CanUndo then
    ApplyStep(FHistory.TakeUndo, True);
end;

procedure TCWSHelpTextEditor.Redo;
begin
  if CanRedo then
    ApplyStep(FHistory.TakeRedo, False);
end;

function TCWSHelpTextEditor.CanUndo: Boolean;
begin
  Result := not ReadOnly and (FHistory <> nil) and FHistory.CanUndo;
end;

function TCWSHelpTextEditor.CanRedo: Boolean;
begin
  Result := not ReadOnly and (FHistory <> nil) and FHistory.CanRedo;
end;

procedure TCWSHelpTextEditor.Cut;
begin
  if ReadOnly then
    Exit;
  BeginInput;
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
  BeginInput;
  Memo.PasteFromClipboard;
end;

procedure TCWSHelpTextEditor.HandleKey(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
var
  LDone: Boolean;
begin
  BeginInput;
  FIsTypingKey := ((KeyChar >= ' ') or (Key = vkBack) or (Key = vkDelete)) and
    ((ssAlt in Shift) or not (ssCtrl in Shift));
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
