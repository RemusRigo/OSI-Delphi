unit wndSysInfo;

interface

uses
   Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
   Dialogs, ExtCtrls, ComCtrls, ImgList, Menus, StdCtrls;

const
   WM_ThreadDoneMsg = WM_User + 8;
   TVM_SETLINECOLOR = 4392;
   TVM_SETTEXTCOLOR = 4382;

type TfrmSysInfo = class(TForm)
   pnlWorking  : TPanel;
   Animate     : TAnimate;
   lvData      : TListView;
   tvItems     : TTreeView;
   imgLstTree  : TImageList;
   imgLstItems : TImageList;
    pnlMachine: TPanel;
    pnlTree: TPanel;
    pnlData: TPanel;
    ProgressBar: TProgressBar;
   procedure FormCreate(Sender: TObject);
   procedure tvItems_DblClick(Sender: TObject);
   procedure lvData_AdvancedCustomDrawItem(Sender: TCustomListView;
      Item: TListItem; State: TCustomDrawState; Stage: TCustomDrawStage;
      var DefaultDraw: Boolean);
   protected
      procedure WMSyscommand(var msg: TWmSysCommand); message WM_SYSCOMMAND;
   private
   public
      infoItem : String;
      procedure AdaptSystemMenu;
      function  GetNodePath(node: TTreeNode; delimiter: string = '\') : String;
      procedure ListView_ResizeColumns;
      procedure ThreadDone(var msg : TMessage); message WM_ThreadDoneMsg;
end;

var
  frmSysInfo : TfrmSysInfo;

implementation

{$R *.dfm}

uses
   clsOSVer, clsFiles, wndAbout, InfoThread, Registry, uxtheme;

const
   CMD_BASE        = $3000;
   CMD_ABOUT       = CMD_BASE + 1;
   MSG_ABOUT       = '&About';

//-------------------------------------------------------------------------------------------------

procedure AddToSystemMenu(SysMenu : hMenu; Caption : string; CmdId : Integer);
var
   MenuItemInfo : TMenuItemInfo;
   Index        : Integer;
begin
   FillChar(MenuItemInfo, SizeOf(MenuItemInfo), 0);
   Index:=GetMenuItemCount(SysMenu);
   MenuItemInfo.cbSize:=44;
   if Caption = '-' then
   begin
      MenuItemInfo.fMask:=MIIM_TYPE;
      MenuItemInfo.fType:=MFT_SEPARATOR;
   end
   else
   begin
      MenuItemInfo.fMask:=MIIM_TYPE or MIIM_ID;
      MenuItemInfo.fType:=MFT_STRING;
      MenuItemInfo.dwTypeData:=PChar(Caption);
      MenuItemInfo.cch:=Length(Caption);
      MenuItemInfo.wID:=CmdId;   // ID must be < $F000
   end;
   InsertMenuItem(SysMenu, Index, True, MenuItemInfo);
end;

//-------------------------------------------------------------------------------------------------

procedure TfrmSysInfo.WMSysCommand(var Msg : TWMSysCommand);
begin // repost system menu items to call window
   case Msg.CmdType of
      CMD_ABOUT:
      begin
         frmAbout:=TfrmAbout.Create(Self);
         frmAbout.ShowModal;
         FreeAndNil(frmAbout);
      end
      else
         inherited; // normal sysmenu handling end;
   end;
end;

//-------------------------------------------------------------------------------------------------

procedure TfrmSysInfo.AdaptSystemMenu;
var
   SysMenu : hMenu;
begin
   SysMenu:=GetSystemMenu(Handle, False);
   if SysMenu > 0 then
   begin
      AddToSystemMenu(SysMenu, MSG_ABOUT, CMD_ABOUT);
   end;
end;

//-------------------------------------------------------------------------------------------------

procedure TfrmSysInfo.ListView_ResizeColumns;
var
   i, j : Integer;
   newWidth : Integer;
   oldWidth : Integer;
   li   : TListItem;
   dc   : HDC;
   tm   : TTextMetric;
begin
   dc:=GetDC(lvData.Handle);
   GetTextMetrics(dc, tm);
   for i:=0 to lvData.Columns.Count-1 do
      for j:=0 to lvData.Items.Count-1 do
      begin
         li:=lvData.Items.Item[j];
         if i=0 then
         begin
            oldWidth:=lvData.Columns[0].Width;
            newWidth:=Length(li.Caption)*tm.tmAveCharWidth;
//            if not (lvData.Columns.Items[i]=0) then
            if newWidth>oldWidth then
               lvData.Columns[0].Width:=newWidth;
         end
         else
         begin
            oldWidth:=lvData.Columns[i].Width;
            newWidth:=Length(li.SubItems.Strings[i-1])*tm.tmAveCharWidth;
//            if not (lvData.Columns.Items[i]=0) then

            if newWidth>oldWidth then
               lvData.Columns[i].Width:=newWidth;
         end;
      end;
end;

//-------------------------------------------------------------------------------------------------

function TfrmSysInfo.GetNodePath(node: TTreeNode; delimiter: string = '\') : String;
begin
   Result:='';
   while Assigned(node) do
    begin
      Result:=delimiter+node.Text+Result;
      node:=node.Parent;
   end;
   if Result <> '' then
      Delete(Result, 1, 1);
end;

//-------------------------------------------------------------------------------------------------

procedure TfrmSysInfo.lvData_AdvancedCustomDrawItem(Sender: TCustomListView;
  Item: TListItem; State: TCustomDrawState; Stage: TCustomDrawStage;
  var DefaultDraw: Boolean);
begin
   if Item.Caption='' then
   begin
      lvData.Canvas.Brush.Color:=clSilver;
      lvData.Canvas.Font.Style:=[fsBold];
   end
   else
   begin
      lvData.Canvas.Brush.Color:=clCream;
      lvData.Canvas.Font.Style:=[];
   end;
end;

//-------------------------------------------------------------------------------------------------

procedure TfrmSysInfo.ThreadDone(var msg : TMessage);
begin
   tvItems.Enabled:=True;
end;

//-------------------------------------------------------------------------------------------------

procedure TfrmSysInfo.tvItems_DblClick(Sender: TObject);
var
   getInfo : GetInfoThread;
begin
   tvItems.Items.BeginUpdate;
   tvItems.Selected.Expanded:=not tvItems.Selected.Expanded;
   tvItems.Items.EndUpdate;
   infoItem:=GetNodePath(tvItems.Selected);
   getInfo:=GetInfoThread.Create(Self);
   tvItems.Enabled:=False;
end;

//--- Main Form -----------------------------------------------------------------------------------

procedure TfrmSysInfo.FormCreate(Sender: TObject);
begin
   Caption:=Caption+' v'+Files.Version.Full(
      ExtractFilePath(ParamStr(0))+'Scanner.mod');
   AdaptSystemMenu;
   tvItems.FullExpand;
   SendMessage(tvItems.Handle, TVM_SETLINECOLOR, 0, ColorToRGB(clBlack));
   SendMessage(tvItems.Handle, TVM_SETTEXTCOLOR, 0, ColorToRGB(clBlack));
end;

//-------------------------------------------------------------------------------------------------

end.
