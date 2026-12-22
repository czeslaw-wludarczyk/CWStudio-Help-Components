unit CWS.Help.Core.Viewer;

{ Framework independent part of the public API of the VCL and FMX controls:
  event types, zoom limits / steps and the decoding of "app:" link parameters.

  Both control layers use these types, so an event handler has the same
  signature in a VCL and in an FMX application. This is the only unit (besides
  the unit of the control) a handler needs for its declaration. RTL only. }

interface

uses
  System.Classes,
  CWS.Help.Core.Document;

const
  /// <summary>Zoom of the viewers in percent: limits and default.</summary>
  CWSHelpMinZoom = 25;
  CWSHelpMaxZoom = 500;
  CWSHelpDefaultZoom = 100;
  /// <summary>Step of ZoomIn / ZoomOut below and above CWSHelpLargeZoom.</summary>
  CWSHelpZoomStep = 10;
  CWSHelpLargeZoomStep = 50;
  CWSHelpLargeZoom = 200;

type
  /// <summary>Same type as in CWS.Help.Core.Document (repeated here so event
  /// handlers can be declared with this unit alone).</summary>
  TCWSHelpLinkTarget = CWS.Help.Core.Document.TCWSHelpLinkTarget;

  /// <summary>Fired when a link is clicked. Set AHandled to True to suppress
  /// the default behaviour.</summary>
  TCWSHelpLinkClickEvent = procedure(Sender: TObject; const ATarget: TCWSHelpLinkTarget;
    var AHandled: Boolean) of object;

  /// <summary>Fired by the viewer for "topic:name#anchor" links (when not
  /// handled earlier).</summary>
  TCWSHelpTopicLinkEvent = procedure(Sender: TObject; const ATopic, AAnchor: string) of object;

  /// <summary>Fired by the container before it follows a link to a topic. Set
  /// AHandled to True to suppress the navigation.</summary>
  TCWSHelpContainerTopicLinkEvent = procedure(Sender: TObject; const ATopic, AAnchor: string;
    var AHandled: Boolean) of object;

  /// <summary>Fired for "app:action?name=value" links. AParams holds
  /// Name=Value pairs; it belongs to the caller and is only valid during the
  /// event.</summary>
  TCWSHelpAppLinkEvent = procedure(Sender: TObject; const AAction: string;
    AParams: TStrings) of object;

  /// <summary>Lets the application supply the image ASource (as written in the
  /// Markdown text): set AStream or AFileName, or leave both unchanged for the
  /// default lookup (help project, then BaseDirectory).
  /// Ownership: a stream assigned to AStream belongs to the image provider,
  /// which reads it from its current position and FREES it right after the
  /// event. Create a new stream for every call and do not free or keep it. When
  /// the stream holds no readable image, AFileName (or ASource when it is empty)
  /// is tried next. The result is cached until the document or BaseDirectory
  /// changes.</summary>
  TCWSHelpResolveImageEvent = procedure(Sender: TObject; const ASource: string;
    var AFileName: string; var AStream: TStream) of object;

  /// <summary>Fired by the container after a topic was opened. ATopic is the
  /// topic id.</summary>
  TCWSHelpTopicChangeEvent = procedure(Sender: TObject; const ATopic: string) of object;

/// <summary>Limits a zoom value to CWSHelpMinZoom..CWSHelpMaxZoom.</summary>
function CWSHelpClampZoom(AZoom: Integer): Integer;
/// <summary>Next larger zoom value of ZoomIn (clamped).</summary>
function CWSHelpZoomIn(AZoom: Integer): Integer;
/// <summary>Next smaller zoom value of ZoomOut (clamped).</summary>
function CWSHelpZoomOut(AZoom: Integer): Integer;
/// <summary>Splits the parameters of an "app:" link ("a=1&amp;b=x%20y") into
/// Name=Value pairs (URL decoded). A parameter without a value is stored as
/// "Name="; the last one of duplicate names wins. AList is cleared first.</summary>
procedure CWSHelpParseLinkParams(const AParams: string; AList: TStrings);

implementation

uses
  System.SysUtils, System.Math, System.NetEncoding;

function CWSHelpClampZoom(AZoom: Integer): Integer;
begin
  Result := EnsureRange(AZoom, CWSHelpMinZoom, CWSHelpMaxZoom);
end;

function CWSHelpZoomIn(AZoom: Integer): Integer;
begin
  if AZoom >= CWSHelpLargeZoom then
    Result := CWSHelpClampZoom(AZoom + CWSHelpLargeZoomStep)
  else
    Result := CWSHelpClampZoom(AZoom + CWSHelpZoomStep);
end;

function CWSHelpZoomOut(AZoom: Integer): Integer;
begin
  if AZoom > CWSHelpLargeZoom then
    Result := CWSHelpClampZoom(AZoom - CWSHelpLargeZoomStep)
  else
    Result := CWSHelpClampZoom(AZoom - CWSHelpZoomStep);
end;

procedure CWSHelpParseLinkParams(const AParams: string; AList: TStrings);
var
  LPair, LName, LValue: string;
  LEq, LIndex: Integer;
begin
  AList.Clear;
  for LPair in AParams.Split(['&']) do
  begin
    if LPair = '' then
      Continue;
    LEq := Pos('=', LPair);
    if LEq > 0 then
    begin
      LName := TNetEncoding.URL.Decode(Copy(LPair, 1, LEq - 1));
      LValue := TNetEncoding.URL.Decode(Copy(LPair, LEq + 1, MaxInt));
    end
    else
    begin
      LName := TNetEncoding.URL.Decode(LPair);
      LValue := '';
    end;
    // not Values[]: assigning an empty value would delete the entry
    LIndex := AList.IndexOfName(LName);
    if LIndex >= 0 then
      AList[LIndex] := LName + AList.NameValueSeparator + LValue
    else
      AList.Add(LName + AList.NameValueSeparator + LValue);
  end;
end;

end.
