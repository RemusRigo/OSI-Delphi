unit wndAbout;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, pngimage, ExtCtrls, StdCtrls;

type
  TfrmAbout = class(TForm)
    imgAbout: TImage;
    lblApp: TLabel;
    lblVer: TLabel;
    btnOk: TButton;
    lblMail: TLabel;
    lblSite: TLabel;
    lblAuth: TLabel;
    pnlAbout: TPanel;
    procedure lblMailClick(Sender: TObject);
    procedure lblMailMouseEnter(Sender: TObject);
    procedure lblMailMouseLeave(Sender: TObject);
    procedure lblSiteClick(Sender: TObject);
    procedure lblSiteMouseEnter(Sender: TObject);
    procedure lblSiteMouseLeave(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
    { Private declarations }
  public
    { Public declarations }
  end;

var
  frmAbout: TfrmAbout;

implementation

uses
   ShellAPI, clsFiles;

{$R *.dfm}

//-------------------------------------------------------------------------------------------------

procedure TfrmAbout.lblMailClick(Sender: TObject);
begin
   ShellExecute(Application.Handle, PChar('open'), PChar('mailto://remusrigo@yahoo.com'),
      PChar(0), nil, SW_NORMAL);
end;

//-------------------------------------------------------------------------------------------------

procedure TfrmAbout.lblMailMouseEnter(Sender: TObject);
begin
   lblMail.Font.Color:=clRed;
end;

//-------------------------------------------------------------------------------------------------

procedure TfrmAbout.lblMailMouseLeave(Sender: TObject);
begin
   lblMail.Font.Color:=clBlue;
end;

//-------------------------------------------------------------------------------------------------

procedure TfrmAbout.lblSiteClick(Sender: TObject);
begin
   ShellExecute(Application.Handle, PChar('open'), PChar('http://rigo.ro'),
      PChar(0), nil, SW_NORMAL);
end;

//-------------------------------------------------------------------------------------------------

procedure TfrmAbout.lblSiteMouseEnter(Sender: TObject);
begin
   lblSite.Font.Color:=clRed;
end;

//-------------------------------------------------------------------------------------------------

procedure TfrmAbout.lblSiteMouseLeave(Sender: TObject);
begin
   lblSite.Font.Color:=clBlue;
end;

//-------------------------------------------------------------------------------------------------

procedure TfrmAbout.FormCreate(Sender: TObject);
begin
   lblVer.Caption:=lblVer.Caption+Files.Version.Full(ParamStr(0));
end;

//-------------------------------------------------------------------------------------------------

end.
