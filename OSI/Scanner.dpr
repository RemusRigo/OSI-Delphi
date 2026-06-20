library Scanner;

uses
  Windows,
  Messages,
  SysUtils,
  Classes,
  Forms,
  wndSysInfo in 'Wnd\wndSysInfo.pas' {frmSysInfo},
  wndAbout in 'Wnd\wndAbout.pas' {frmAbout},
  InfoThread in 'Lib\InfoThread.pas',
  WbemScripting_TLB in 'D:\My Lib\Delphi\Imports\WbemScripting_TLB.pas',
  clsFiles in 'D:\My Lib\Delphi\Lib\clsFiles.pas',
  clsOSVer in 'D:\My Lib\Delphi\Lib\clsOSVer.pas',
  libWMI in 'D:\My Lib\Delphi\Lib\libWMI.pas',
  InfoThreadData in 'Lib\InfoThreadData.pas';

{$E mod}
{$R *.res}

procedure StartOSI;
begin
   with TfrmSysInfo.Create(nil) do
   try
      ShowModal;
   finally
      Free;
   end;
end;

exports StartOSI;

begin
end.
