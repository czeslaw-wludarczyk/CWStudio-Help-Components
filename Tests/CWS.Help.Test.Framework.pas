unit CWS.Help.Test.Framework;

{ Minimal self-contained test runner with per-test leak detection.
  Every test is executed twice: the first pass warms up lazily created RTL
  state (and reports failures), the second pass compares the number of
  allocated heap blocks before/after each test to detect leaks. }

interface

uses
  System.SysUtils, System.Generics.Collections;

type
  ETestFailure = class(Exception);

  TTestProc = reference to procedure;

  TTestRunner = class
  private type
    TTestCase = record
      Name: string;
      Proc: TTestProc;
    end;
  private
    FTests: TList<TTestCase>;
    FFilter: string;
    class function AllocatedBlocks: NativeUInt; static;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(const AName: string; const AProc: TTestProc);
    /// <summary>Runs all tests; returns the number of failed or leaking tests.</summary>
    function Run: Integer;
    /// <summary>Only tests whose name contains the filter are run.</summary>
    property Filter: string read FFilter write FFilter;
  end;

procedure Check(ACondition: Boolean; const AMessage: string = '');
procedure CheckEquals(const AExpected, AActual: string; const AMessage: string = ''); overload;
procedure CheckEquals(AExpected, AActual: Integer; const AMessage: string = ''); overload;
procedure CheckFloat(AExpected, AActual: Single; const AMessage: string = '';
  ATolerance: Single = 0.01);
procedure Fail(const AMessage: string);
/// <summary>Joins lines with #10 and appends a final #10 (dump format).</summary>
function Lines(const ALines: array of string): string;

implementation

uses
  System.Diagnostics;

function Escape(const AText: string): string;
begin
  Result := AText.Replace(#10, '\n'#10);
end;

procedure Fail(const AMessage: string);
begin
  raise ETestFailure.Create(AMessage);
end;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then
    Fail('Check failed: ' + AMessage);
end;

procedure CheckEquals(const AExpected, AActual: string; const AMessage: string);
begin
  if AExpected <> AActual then
    Fail(Format('%s'#10'--- expected:'#10'%s'#10'--- actual:'#10'%s', [AMessage, Escape(AExpected),
      Escape(AActual)]));
end;

procedure CheckEquals(AExpected, AActual: Integer; const AMessage: string);
begin
  if AExpected <> AActual then
    Fail(Format('%s: expected %d, actual %d', [AMessage, AExpected, AActual]));
end;

procedure CheckFloat(AExpected, AActual: Single; const AMessage: string; ATolerance: Single);
begin
  if Abs(AExpected - AActual) > ATolerance then
    Fail(Format('%s: expected %.3f, actual %.3f', [AMessage, AExpected, AActual]));
end;

function Lines(const ALines: array of string): string;
var
  LLine: string;
begin
  Result := '';
  for LLine in ALines do
    Result := Result + LLine + #10;
end;

{ TTestRunner }

constructor TTestRunner.Create;
begin
  inherited Create;
  FTests := TList<TTestCase>.Create;
end;

destructor TTestRunner.Destroy;
begin
  FTests.Free;
  inherited;
end;

procedure TTestRunner.Add(const AName: string; const AProc: TTestProc);
var
  LCase: TTestCase;
begin
  LCase.Name := AName;
  LCase.Proc := AProc;
  FTests.Add(LCase);
end;

class function TTestRunner.AllocatedBlocks: NativeUInt;
var
  LState: TMemoryManagerState;
  LIndex: Integer;
begin
  {$WARN SYMBOL_PLATFORM OFF}
  GetMemoryManagerState(LState);
  {$WARN SYMBOL_PLATFORM ON}
  Result := LState.AllocatedMediumBlockCount + LState.AllocatedLargeBlockCount;
  for LIndex := Low(LState.SmallBlockTypeStates) to High(LState.SmallBlockTypeStates) do
    Inc(Result, LState.SmallBlockTypeStates[LIndex].AllocatedBlockCount);
end;

function TTestRunner.Run: Integer;
var
  LIndex, LPassed, LFailed, LLeaking, LRun: Integer;
  LCase: TTestCase;
  LFailedFlags: TArray<Boolean>;
  LBefore, LAfter: NativeUInt;
  LWatch: TStopwatch;
begin
  LPassed := 0;
  LFailed := 0;
  LLeaking := 0;
  LRun := 0;
  SetLength(LFailedFlags, FTests.Count);
  LWatch := TStopwatch.StartNew;
  // Pass 1: correctness.
  for LIndex := 0 to FTests.Count - 1 do
  begin
    LCase := FTests[LIndex];
    if (FFilter <> '') and not LCase.Name.Contains(FFilter) then
      Continue;
    Inc(LRun);
    try
      LCase.Proc();
      Inc(LPassed);
    except
      on E: Exception do
      begin
        LFailedFlags[LIndex] := True;
        Inc(LFailed);
        Writeln('FAIL  ', LCase.Name);
        Writeln('      ', E.ClassName, ': ', E.Message);
      end;
    end;
  end;
  // Pass 2: leak detection for passed tests.
  for LIndex := 0 to FTests.Count - 1 do
  begin
    LCase := FTests[LIndex];
    if LFailedFlags[LIndex] or ((FFilter <> '') and not LCase.Name.Contains(FFilter)) then
      Continue;
    LBefore := AllocatedBlocks;
    try
      LCase.Proc();
    except
      on E: Exception do
        Writeln('FAIL  ', LCase.Name, ' (second run): ', E.Message);
    end;
    LAfter := AllocatedBlocks;
    if LAfter <> LBefore then
    begin
      Inc(LLeaking);
      Writeln(Format('LEAK  %s: %d block(s)', [LCase.Name, Integer(LAfter) - Integer(LBefore)]));
    end;
  end;
  Writeln;
  Writeln(Format('Tests run: %d, passed: %d, failed: %d, leaking: %d (%d ms)',
    [LRun, LPassed, LFailed, LLeaking, LWatch.ElapsedMilliseconds]));
  Result := LFailed + LLeaking;
end;

end.
