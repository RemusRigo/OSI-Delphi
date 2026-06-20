unit _Monitor;

interface

function GetMonVRefresh : Integer;

implementation

uses
   Windows, Graphics;

function GetDesktopCanvas: TCanvas;
var
    dc : HDc;
begin
    dc:=GetWindowDC(GetDeskTopWindow);
    result:=TCanvas.Create;
    result.Handle:=dc;
end;

function GetMonVRefresh : Integer;
var
   dskCanvas : TCanvas;
begin
   dskCanvas:=GetDesktopCanvas;
   Result:=GetDeviceCaps(dskCanvas.Handle, VREFRESH)
end;

end.
