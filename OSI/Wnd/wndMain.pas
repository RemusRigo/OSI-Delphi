unit wndMain;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs;

type
  TForm1 = class(TForm)
    procedure FormCreate(Sender: TObject);
  private
    { Private declarations }
  public
    { Public declarations }
  end;

var
  Form1: TForm1;

implementation

{$R *.dfm}

procedure StartOSI; external 'Scanner.mod';

procedure TForm1.FormCreate(Sender: TObject);
begin
   StartOSI;
   form1.Visible:=False;
   form1.Hide;
end;

end.
