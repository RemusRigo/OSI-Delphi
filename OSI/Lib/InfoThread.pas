unit InfoThread;

interface

uses
   Classes, wndSysInfo, Dialogs;

//-------------------------------------------------------------------------------------------------

type GetInfoThread=class(TThread)
   OwnerForm : TfrmSysInfo;
   machine   : String;
   private
   protected
      procedure Execute; override;
   published
      constructor Create(Owner : TfrmSysInfo);
      destructor Destroy; override;
end;

//-------------------------------------------------------------------------------------------------

implementation

uses
   Windows, ComCtrls, SysUtils, Registry, Graphics,
   clsOSVer, clsFiles,
   ActiveX, libWMI,
   InfoThreadData;

//-------------------------------------------------------------------------------------------------

function GetMonVRefresh : Integer;
   external 'ScannerLib.mod';
function GetCPUSpeed : Double;
   external 'ScannerLib.mod';

//-------------------------------------------------------------------------------------------------

constructor GetInfoThread.Create(Owner : TfrmSysInfo);
begin
   inherited Create(True);
   OwnerForm := Owner;
   Priority := tpHigher;
   FreeOnTerminate := True;
   Suspended := False;
//   machine:=OwnerForm.cbMachine.Text;
end;

//-------------------------------------------------------------------------------------------------

destructor GetInfoThread.Destroy;
begin
  PostMessage(OwnerForm.Handle, WM_ThreadDoneMsg, Self.ThreadID, 0);
  inherited destroy;
end;

//-------------------------------------------------------------------------------------------------

procedure GetInfoThread.Execute;
const
   pbColumnIndex = 1;
   pbMax         = 100;

   PROCESSOR_ARCHITECTURE_INTEL   = 0;
   PROCESSOR_ARCHITECTURE_IA64    = 6;
   PROCESSOR_ARCHITECTURE_AMD64   = 9;
   PROCESSOR_ARCHITECTURE_UNKNOWN = $FFFF;
   PROCESSOR_INTEL_386            = 386;
   PROCESSOR_INTEL_486            = 468;
   PROCESSOR_INTEL_PENTIUM        = 586;
   PROCESSOR_INTEL_IA64           = 2200;
   PROCESSOR_AMD_X8664            = 8664;

   PF_FLOATING_POINT_PRECISION_ERRATA = 0;
   PF_FLOATING_POINT_EMULATED         = 1;
   PF_COMPARE_EXCHANGE_DOUBLE         = 2;
   PF_MMX_INSTRUCTIONS_AVAILABLE      = 3;
   PF_XMMI_INSTRUCTIONS_AVAILABLE     = 6;
   PF_3DNOW_INSTRUCTIONS_AVAILABLE    = 7;
   PF_RDTSC_INSTRUCTION_AVAILABLE     = 8;
   PF_PAE_ENABLED                     = 9;
   PF_XMMI64_INSTRUCTIONS_AVAILABLE   = 10;
   PF_NX_ENABLED                      = 12;
   PF_SSE3_INSTRUCTIONS_AVAILABLE     = 13;
   PF_COMPARE_EXCHANGE128             = 14;
   PF_COMPARE64_EXCHANGE128           = 15;
   PF_CHANNELS_ENABLED                = 16;
   PF_XSAVE_ENABLED                   = 17;

   NID_NOT_STARTED      = $0;
   NID_INTEGRATED_TOUCH = $1;
   NID_EXTERNAL_TOUCH   = $2;
   NID_INTEGRATED_PEN   = $4;
   NID_EXTERNAL_PEN     = $8;
   NID_MULTI_INPUT      = $40;
   NID_READY            = $80;
var
   si     : SYSTEM_INFO;
   li     : TListItem;
   lv     : TListView;
   ms     : TMemoryStatus;
   i      : Integer;
   regKey : TRegistry;
   item      : String;
   tmpI      : Integer;
   tmpS      : String;
   countItems : Integer;
   pb         : TProgressBar;
begin
   i:=0;
   pb:=OwnerForm.ProgressBar;
   pb.Min:=0;
   pb.Position:=0;
   item:=OwnerForm.infoItem;
   lv:=OwnerForm.lvData;

   //---------------------------------------------------------------------------
   if item='OS' then
   begin
      lv.Clear;
      lv.Columns.Items[0].Width:=120;
      lv.Columns.Items[1].Width:=200;
      lv.Columns.Items[2].Width:=0;
      pb.Max:=9;

      li:=lv.Items.Add;
      li.ImageIndex:=2;
      li.Caption:='Operating System';
      li.SubItems.Add('Microsoft Windows '+OS.Version.ProductName);
      li.SubItems.Add('');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=2;
      li.Caption:='Product Type';
      li.SubItems.Add(OS.Version.ProductType);
      li.SubItems.Add('');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=2;
      li.Caption:='System Type';
      if OS.Version.IsWOW64 then
         li.SubItems.Add('x64')
      else
         li.SubItems.Add('x86');
      li.SubItems.Add('');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=2;
      li.Caption:='Service Pack';
      li.SubItems.Add(OS.Version.CSD);
      li.SubItems.Add('');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=2;
      li.Caption:='Major version';
      li.SubItems.Add(IntToStr(OS.Version.MajorVersion));
      li.SubItems.Add('');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=2;
      li.Caption:='Minor version';
      li.SubItems.Add(IntToStr(OS.Version.MinorVersion));
      li.SubItems.Add('');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=2;
      li.Caption:='Build';
      li.SubItems.Add(IntToStr(OS.Version.BuildNumber));
      li.SubItems.Add('');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=2;
      li.Caption:='Computer Name';
      li.SubItems.Add(OS.Computer.GetName);
      li.SubItems.Add('');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=2;
      li.Caption:='User Name';
      li.SubItems.Add(OS.User.GetName);
      li.SubItems.Add('');
      pb.Position:=pb.Position+1;
   end
   //---------------------------------------------------------------------------
   else if item='OS\Operating System' then
   begin
      pb.Max:=63;
      CoInitialize(nil);
      lv.Clear;
      lv.Columns.Items[0].Width:=200;
      lv.Columns.Items[1].Width:=300;
      lv.Columns.Items[2].Width:=0;

      // http://msdn.microsoft.com/en-us/library/aa394239(VS.85).aspx
      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Caption';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','Caption'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Description';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','Description'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','Name'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Build Type';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','BuildType'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Build Number';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','BuildNumber'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='CSD Version';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','CSDVersion'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Service Pack Major Version';
      li.SubItems.Add(IntToStr(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','ServicePackMajorVersion')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Service Pack Minor Version';
      li.SubItems.Add(IntToStr(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','ServicePackMinorVersion')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='OS SKU';
      case WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','OperatingSystemSKU') of
         0:  li.SubItems.Add('Undefined');
         1:  li.SubItems.Add('Ultimate Edition');
         2:  li.SubItems.Add('Home Basic Edition');
         3:  li.SubItems.Add('Home Premium Edition');
         4:  li.SubItems.Add('Enterprise Edition');
         5:  li.SubItems.Add('Home Basic N Edition');
         6:  li.SubItems.Add('Business Edition');
         7:  li.SubItems.Add('Standard Server Edition');
         8:  li.SubItems.Add('Datacenter Server Edition');
         9:  li.SubItems.Add('Small Business Server Edition');
         10: li.SubItems.Add('Enterprise Server Edition');
         11: li.SubItems.Add('Starter Edition');
         12: li.SubItems.Add('Datacenter Server Core Edition');
         13: li.SubItems.Add('Standard Server Core Edition');
         14: li.SubItems.Add('Enterprise Server Core Edition');
         15: li.SubItems.Add('Enterprise Server Edition for Itanium-Based Systems');
         16: li.SubItems.Add('Business N Edition');
         17: li.SubItems.Add('Web Server Edition');
         18: li.SubItems.Add('Cluster Server Edition');
         19: li.SubItems.Add('Home Server Edition');
         20: li.SubItems.Add('Storage Express Server Edition');
         21: li.SubItems.Add('Storage Standard Server Edition');
         22: li.SubItems.Add('Storage Workgroup Server Edition');
         23: li.SubItems.Add('Storage Enterprise Server Edition');
         24: li.SubItems.Add('Server For Small Business Edition');
         25: li.SubItems.Add('Small Business Server Premium Edition');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='OS Type';
      case WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','OSType') of
         0:  li.SubItems.Add('Unknown');
         1:  li.SubItems.Add('Other');
         2:  li.SubItems.Add('MACROS');
         3:  li.SubItems.Add('ATTUNIX');
         4:  li.SubItems.Add('DGUX');
         5:  li.SubItems.Add('DECNT');
         6:  li.SubItems.Add('Digital UNIX');
         7:  li.SubItems.Add('OpenVMS');
         8:  li.SubItems.Add('HPUX');
         9:  li.SubItems.Add('AIX');
         10: li.SubItems.Add('MVS');
         11: li.SubItems.Add('OS400');
         12: li.SubItems.Add('OS/2');
         13: li.SubItems.Add('JavaVM');
         14: li.SubItems.Add('MSDOS');
         15: li.SubItems.Add('WIN3x');
         16: li.SubItems.Add('WIN95');
         17: li.SubItems.Add('WIN98');
         18: li.SubItems.Add('WINNT');
         19: li.SubItems.Add('WINCE');
         20: li.SubItems.Add('NCR3000');
         21: li.SubItems.Add('NetWare');
         22: li.SubItems.Add('OSF');
         23: li.SubItems.Add('DC/OS');
         24: li.SubItems.Add('Reliant UNIX');
         25: li.SubItems.Add('SCO UnixWare');
         26: li.SubItems.Add('SCO OpenServer');
         27: li.SubItems.Add('Sequent');
         28: li.SubItems.Add('IRIX');
         29: li.SubItems.Add('Solaris');
         30: li.SubItems.Add('SunOS');
         31: li.SubItems.Add('U6000');
         32: li.SubItems.Add('ASERIES');
         33: li.SubItems.Add('TandemNSK');
         34: li.SubItems.Add('TandemNT');
         35: li.SubItems.Add('BS2000');
         36: li.SubItems.Add('LINUX');
         37: li.SubItems.Add('Lynx');
         38: li.SubItems.Add('XENIX');
         39: li.SubItems.Add('VM/ESA');
         40: li.SubItems.Add('Interactive UNIX');
         41: li.SubItems.Add('BSDUNIX');
         42: li.SubItems.Add('FreeBSD');
         43: li.SubItems.Add('NetBSD');
         44: li.SubItems.Add('GNU Hurd');
         45: li.SubItems.Add('OS9');
         46: li.SubItems.Add('MACH Kernel');
         47: li.SubItems.Add('Inferno');
         48: li.SubItems.Add('QNX');
         49: li.SubItems.Add('EPOC');
         50: li.SubItems.Add('IxWorks');
         51: li.SubItems.Add('VxWorks');
         52: li.SubItems.Add('MiNT');
         53: li.SubItems.Add('BeOS');
         54: li.SubItems.Add('HP MPE');
         55: li.SubItems.Add('NextStep');
         56: li.SubItems.Add('PalmPilot');
         57: li.SubItems.Add('Rhapsody');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Product Suite';
      case WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','OSProductSuite') of
         1:     li.SubItems.Add('Small Business');
         2:     li.SubItems.Add('Enterprise');
         4:     li.SubItems.Add('BackOffice');
         8:     li.SubItems.Add('Communication Server');
         16:    li.SubItems.Add('Terminal Services');
         32:    li.SubItems.Add('Small Business (Restricted)');
         64:    li.SubItems.Add('Embedded NT');
         128:   li.SubItems.Add('Data Center');
         256:   li.SubItems.Add('Terminal Services is installed, but only one interactive session is supported');
         512:   li.SubItems.Add('Windows XP Home Edition');
         1024:  li.SubItems.Add('Web Edition');
         8192:  li.SubItems.Add('Windows Storage Server 2003 R2');
         16384: li.SubItems.Add('Windows Storage Server 2003 R2');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Product Type';
      case WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','ProductType') of
         1: li.SubItems.Add('Work Station');
         2: li.SubItems.Add('Domain Controller');
         3: li.SubItems.Add('Server');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Suite Mask';
      li.SubItems.Add(IntToStr(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','SuiteMask')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='';
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Registered User';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','RegisteredUser'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Organization';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','Organization'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Serial #';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','SerialNumber'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='# Of Licensed Users';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','NumberOfLicensedUsers'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='';
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Install Date';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','InstallDate'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Boot Device';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','BootDevice'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Last BootUp Time';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','LastBootUpTime'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Local Date Time';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','LocalDateTime'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='OS Architecture';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','OSArchitecture'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Country Code';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','CountryCode'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Code set (code page)';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','CodeSet'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Language';
      case WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','OSLanguage') of
         1:     li.SubItems.Add('Arabic');
         4:     li.SubItems.Add('Chinese (Simplified) - China');
         9:     li.SubItems.Add('English');
         1025:  li.SubItems.Add('Arabic ñ Saudi Arabia');
         1026:  li.SubItems.Add('Bulgarian');
         1027:  li.SubItems.Add('Catalan');
         1028:  li.SubItems.Add('Chinese (Traditional) ñ Taiwan');
         1029:  li.SubItems.Add('Czech');
         1030:  li.SubItems.Add('Danish');
         1031:  li.SubItems.Add('German ñ Germany');
         1032:  li.SubItems.Add('Greek');
         1033:  li.SubItems.Add('English ñ United States');
         1034:  li.SubItems.Add('Spanish ñ Traditional Sort');
         1035:  li.SubItems.Add('Finnish');
         1036:  li.SubItems.Add('French ñ France');
         1037:  li.SubItems.Add('Hebrew');
         1038:  li.SubItems.Add('Hungarian');
         1039:  li.SubItems.Add('Icelandic');
         1040:  li.SubItems.Add('Italian ñ Italy');
         1041:  li.SubItems.Add('Japanese');
         1042:  li.SubItems.Add('Korean');
         1043:  li.SubItems.Add('Dutch ñ Netherlands');
         1044:  li.SubItems.Add('Norwegian ñ Bokmal');
         1045:  li.SubItems.Add('Polish');
         1046:  li.SubItems.Add('Polish');
         1047:  li.SubItems.Add('Rhaeto-Romanic');
         1048:  li.SubItems.Add('Romanian');
         1049:  li.SubItems.Add('Russian');
         1050:  li.SubItems.Add('Croatian');
         1051:  li.SubItems.Add('Slovak');
         1052:  li.SubItems.Add('Albanian');
         1053:  li.SubItems.Add('Swedish');
         1054:  li.SubItems.Add('Thai');
         1055:  li.SubItems.Add('Turkish');
         1056:  li.SubItems.Add('Urdu');
         1057:  li.SubItems.Add('Indonesian');
         1058:  li.SubItems.Add('Ukrainian');
         1059:  li.SubItems.Add('Belarusian');
         1060:  li.SubItems.Add('Slovenian');
         1061:  li.SubItems.Add('Estonian');
         1062:  li.SubItems.Add('Latvian');
         1063:  li.SubItems.Add('Lithuanian');
         1065:  li.SubItems.Add('Persian');
         1066:  li.SubItems.Add('Vietnamese');
         1069:  li.SubItems.Add('Basque');
         1070:  li.SubItems.Add('Serbian');
         1071:  li.SubItems.Add('Macedonian (F.Y.R.O. Macedonia)');
         1072:  li.SubItems.Add('Sutu');
         1073:  li.SubItems.Add('Tsonga');
         1074:  li.SubItems.Add('Tswana');
         1076:  li.SubItems.Add('Xhosa');
         1077:  li.SubItems.Add('Zulu');
         1078:  li.SubItems.Add('Afrikaans');
         1080:  li.SubItems.Add('Faeroese');
         1081:  li.SubItems.Add('Hindi');
         1082:  li.SubItems.Add('Maltese');
         1084:  li.SubItems.Add('Scottish Gaelic');
         1085:  li.SubItems.Add('Yiddish');
         1086:  li.SubItems.Add('Malay ñ Malaysia');
         2049:  li.SubItems.Add('Arabic ñ Iraq');
         2052:  li.SubItems.Add('Chinese (Simplified) ñ PRC');
         2055:  li.SubItems.Add('German ñ Switzerland');
         2057:  li.SubItems.Add('English ñ United Kingdom');
         2058:  li.SubItems.Add('Spanish ñ Mexico');
         2060:  li.SubItems.Add('French ñ Belgium');
         2064:  li.SubItems.Add('Italian ñ Switzerland');
         2067:  li.SubItems.Add('Dutch ñ Belgium');
         2068:  li.SubItems.Add('Norwegian ñ Nynorsk');
         2070:  li.SubItems.Add('Portuguese ñ Portugal');
         2072:  li.SubItems.Add('Romanian ñ Moldova');
         2073:  li.SubItems.Add('Russian ñ Moldova');
         2074:  li.SubItems.Add('Russian ñ Moldova');
         2077:  li.SubItems.Add('Swedish ñ Finland');
         3073:  li.SubItems.Add('Arabic ñ Egypt');
         3076:  li.SubItems.Add('Chinese (Traditional) ñ Hong Kong SAR');
         3079:  li.SubItems.Add('German ñ Austria');
         3081:  li.SubItems.Add('English ñ Australia');
         3082:  li.SubItems.Add('Spanish ñ International Sort');
         3084:  li.SubItems.Add('French ñ Canada');
         3098:  li.SubItems.Add('Serbian ñ Cyrillic');
         4097:  li.SubItems.Add('Arabic ñ Libya');
         4100:  li.SubItems.Add('Chinese (Simplified) ñ Singapore');
         4103:  li.SubItems.Add('German ñ Luxembourg');
         4105:  li.SubItems.Add('English ñ Canada');
         4106:  li.SubItems.Add('Spanish ñ Guatemala');
         4108:  li.SubItems.Add('French ñ Switzerland');
         5121:  li.SubItems.Add('Arabic ñ Algeria');
         5127:  li.SubItems.Add('German ñ Liechtenstein');
         5129:  li.SubItems.Add('English ñ New Zealand');
         5130:  li.SubItems.Add('Spanish ñ Costa Rica');
         5132:  li.SubItems.Add('French ñ Luxembourg');
         6145:  li.SubItems.Add('Arabic ñ Morocco');
         6153:  li.SubItems.Add('English ñ Ireland');
         6154:  li.SubItems.Add('Spanish ñ Panama');
         7169:  li.SubItems.Add('Arabic ñ Tunisia');
         7177:  li.SubItems.Add('English ñ South Africa');
         7178:  li.SubItems.Add('Spanish ñ Dominican Republic');
         8193:  li.SubItems.Add('Arabic ñ Oman');
         8201:  li.SubItems.Add('English ñ Jamaica');
         8202:  li.SubItems.Add('Spanish ñ Venezuela');
         9217:  li.SubItems.Add('Arabic ñ Yemen');
         9226:  li.SubItems.Add('Spanish ñ Colombia');
         10241: li.SubItems.Add('Arabic ñ Syria');
         10249: li.SubItems.Add('English ñ Belize');
         10250: li.SubItems.Add('Spanish ñ Peru');
         11265: li.SubItems.Add('Arabic ñ Jordan');
         11273: li.SubItems.Add('English ñ Trinidad');
         11274: li.SubItems.Add('Spanish ñ Argentina');
         12289: li.SubItems.Add('Arabic ñ Lebanon');
         12298: li.SubItems.Add('Spanish ñ Ecuador');
         13313: li.SubItems.Add('Arabic ñ Kuwait');
         13322: li.SubItems.Add('Spanish ñ Chile');
         14337: li.SubItems.Add('Arabic ñ U.A.E.');
         14346: li.SubItems.Add('Spanish ñ Uruguay');
         15361: li.SubItems.Add('Arabic ñ Bahrain');
         15370: li.SubItems.Add('Spanish ñ Paraguay');
         16385: li.SubItems.Add('Arabic ñ Qatar');
         16394: li.SubItems.Add('Spanish ñ Bolivia');
         17418: li.SubItems.Add('Spanish ñ El Salvador');
         18442: li.SubItems.Add('Spanish ñ Honduras');
         19466: li.SubItems.Add('Spanish ñ Nicaragua');
         20490: li.SubItems.Add('Spanish ñ Puerto Rico');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Creation Class Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','CreationClassName'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='CS Creation Class Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','CSCreationClassName'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='CS Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','CSName'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Current Time Zone';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','CurrentTimeZone'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='DEP (Data Execution Prevention)';
      if WMI_ReadBoolean(1,machine, 'root\cimv2', 'Win32_OperatingSystem','DataExecutionPrevention_Available') then
         li.SubItems.Add('Available')
      else
         li.SubItems.Add('Not available');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='DEP x86';
      if WMI_ReadBoolean(1,machine, 'root\cimv2', 'Win32_OperatingSystem','DataExecutionPrevention_32BitApplications') then
         li.SubItems.Add('Available')
      else
         li.SubItems.Add('Not available');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='DEP Drivers';
      if WMI_ReadBoolean(1,machine, 'root\cimv2', 'Win32_OperatingSystem','DataExecutionPrevention_Drivers') then
         li.SubItems.Add('Available')
      else
         li.SubItems.Add('Not available');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='DEP Support Policy';
      case WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','DataExecutionPrevention_SupportPolicy') of
         0: li.SubItems.Add('Always Off (DEP is turned off for all 32-bit applications on the computer with no exceptions)');
         1: li.SubItems.Add('Always On (DEP is enabled for all 32-bit applications on the computer)');
         2: li.SubItems.Add('Opt In (DEP is enabled for a limited number of binaries, the kernel, and all Windows-based services)');
         3: li.SubItems.Add('Opt Out (DEP is enabled by default for all 32-bit applications)');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Debugging version of User.exe is installed';
      if WMI_ReadBoolean(1,machine, 'root\cimv2', 'Win32_OperatingSystem','Debug') then
         li.SubItems.Add('Installed')
      else
         li.SubItems.Add('Not installed');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='OS is distributed across several computer system nodes';
      if WMI_ReadBoolean(1,machine, 'root\cimv2', 'Win32_OperatingSystem','Distributed') then
         li.SubItems.Add('True')
      else
         li.SubItems.Add('False');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Encryption Level';
      li.SubItems.Add(IntToStr(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','EncryptionLevel'))+' bit');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Foreground App Boost';
      case WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','ForegroundApplicationBoost') of
         0: li.SubItems.Add('None');
         1: li.SubItems.Add('Minimum');
         2: li.SubItems.Add('Maximum (default)');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Free Physical Memory';
      li.SubItems.Add(IntToStr(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','FreePhysicalMemory')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Free Space In Paging Files';
      li.SubItems.Add(IntToStr(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','FreeSpaceInPagingFiles')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Free Virtual Memory';
      li.SubItems.Add(IntToStr(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','FreeVirtualMemory')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Large System Cache';
      li.SubItems.Add(IntToStr(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','LargeSystemCache')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Locale';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','Locale'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Manufacturer';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','Manufacturer'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Max Number Of Processes';
      li.SubItems.Add(IntToStr(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','MaxNumberOfProcesses')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Max Process Memory Size';
      li.SubItems.Add(IntToStr(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','MaxProcessMemorySize')));
      pb.Position:=pb.Position+1;

      // array???
      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='MUILanguages';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','MUILanguages'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Number Of Processes';
      li.SubItems.Add(IntToStr(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','NumberOfProcesses')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Number Of Users';
      li.SubItems.Add(IntToStr(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','NumberOfUsers')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Other Type Description';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','OtherTypeDescription'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='PAE Enabled';
      if WMI_ReadBoolean(1,machine, 'root\cimv2', 'Win32_OperatingSystem','PAEEnabled') then
         li.SubItems.Add('Enabled')
      else
         li.SubItems.Add('Disabled');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Plus Product ID';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','PlusProductID'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Plus Version Number';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','PlusVersionNumber'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Is the primary OS';
      if WMI_ReadBoolean(1,machine, 'root\cimv2', 'Win32_OperatingSystem','Primary') then
         li.SubItems.Add('True')
      else
         li.SubItems.Add('False');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Size Stored In Paging Files';
      li.SubItems.Add(IntToStr(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem','SizeStoredInPagingFiles')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Status';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','Status'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='System Device';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','SystemDevice'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='System Directory';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','SystemDirectory'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='System Drive';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','SystemDrive'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Total Swap Space Size';
      li.SubItems.Add(IntToStr(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem', 'TotalSwapSpaceSize')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Total Virtual Memory Size';
      li.SubItems.Add(IntToStr(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem', 'TotalVirtualMemorySize')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Total Visible Memory Size';
      li.SubItems.Add(IntToStr(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_OperatingSystem', 'TotalVisibleMemorySize')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Version';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem', 'Version'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='WindowsDirectory';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_OperatingSystem','WindowsDirectory'));
      pb.Position:=pb.Position+1;
   end
   //---------------------------------------------------------------------------
   else if item='OS\Boot Configuration' then
   begin
      pb.Max:=9;
      CoInitialize(nil);
      lv.Clear;
      lv.Columns.Items[0].Width:=200;
      lv.Columns.Items[1].Width:=400;
      lv.Columns.Items[2].Width:=0;

      // http://msdn.microsoft.com/en-us/library/aa394078(VS.85).aspx
      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Boot Directory';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BootConfiguration','BootDirectory'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Caption';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BootConfiguration','Caption'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Configuration Path';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BootConfiguration','ConfigurationPath'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Description';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BootConfiguration','Description'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Last Drive';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BootConfiguration','LastDrive'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BootConfiguration','Name'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Scratch Directory';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BootConfiguration','ScratchDirectory'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Setting ID';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BootConfiguration','SettingID'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Temp Directory';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BootConfiguration','TempDirectory'));
      pb.Position:=pb.Position+1;
   end
   //---------------------------------------------------------------------------
   else if item='OS\Desktop\Metrics' then
   begin
      pb.Max:=84;
      lv.Clear;
      lv.Columns.Items[0].Width:=230;
      lv.Columns.Items[1].Width:=110;
      lv.Columns.Items[2].Width:=300;

      // http://msdn.microsoft.com/en-us/library/ms724385(VS.85).aspx
      // 0
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXSCREEN)+': SM_CXSCREEN';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXSCREEN)));
      li.SubItems.Add('Width of the screen of the primary display monitor');
      pb.Position:=pb.Position+1;

      // 1
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYSCREEN)+': SM_CYSCREEN';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYSCREEN)));
      li.SubItems.Add('Height of the screen of the primary display monitor');
      pb.Position:=pb.Position+1;

      // 2
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXVSCROLL)+': SM_CXVSCROLL';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXVSCROLL)));
      li.SubItems.Add('Width of a vertical scroll bar');
      pb.Position:=pb.Position+1;

      // 4
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYCAPTION)+': SM_CYCAPTION';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYCAPTION)));
      li.SubItems.Add('Caption height');
      pb.Position:=pb.Position+1;

      // 5 = SM_CXEDGE
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXBORDER)+': SM_CXBORDER';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXBORDER)));
      li.SubItems.Add('Width of a window border');
      pb.Position:=pb.Position+1;

      // 6 = SM_CYEDGE
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYBORDER)+': SM_CYBORDER';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYBORDER)));
      li.SubItems.Add('Height of a window border');
      pb.Position:=pb.Position+1;

      // 7 = SM_CXFIXEDFRAME
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXDLGFRAME)+': SM_CXDLGFRAME';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXDLGFRAME)));
      li.SubItems.Add('Height of the vertical border (Thickness of the frame around the perimeter of a window that has a caption but is not sizable)');
      pb.Position:=pb.Position+1;

      // 8 = SM_CYFIXEDFRAME
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYDLGFRAME)+': SM_CYDLGFRAME';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYDLGFRAME)));
      li.SubItems.Add('Width of the vertical border (Thickness of the frame around the perimeter of a window that has a caption but is not sizable)');
      pb.Position:=pb.Position+1;

      // 9
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYVTHUMB)+': SM_CYVTHUMB';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYVTHUMB)));
      li.SubItems.Add('Height of the thumb box in a vertical scroll bar');
      pb.Position:=pb.Position+1;

      // 10
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXHTHUMB)+': SM_CXHTHUMB';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXHTHUMB)));
      li.SubItems.Add('Width of the thumb box in a horizontal scroll bar');
      pb.Position:=pb.Position+1;

      // 11
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXICON)+': SM_CXICON';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXICON)));
      li.SubItems.Add('Default icon width');
      pb.Position:=pb.Position+1;

      // 12
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYICON)+': SM_CYICON';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYICON)));
      li.SubItems.Add('Default icon height');
      pb.Position:=pb.Position+1;

      // 13
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXCURSOR)+': SM_CXCURSOR';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXCURSOR)));
      li.SubItems.Add('Cursor width');
      pb.Position:=pb.Position+1;

      // 14
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYCURSOR)+': SM_CYCURSOR';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYCURSOR)));
      li.SubItems.Add('Cursor height(px)');
      pb.Position:=pb.Position+1;

      // 15
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYMENU)+': SM_CYMENU';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYMENU)));
      li.SubItems.Add('Height of a single-line menu bar');
      pb.Position:=pb.Position+1;

      // 16
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXFULLSCREEN)+': SM_CXFULLSCREEN';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXFULLSCREEN)));
      li.SubItems.Add('Width of the client area for a full-screen window on the primary display monitor');
      pb.Position:=pb.Position+1;

      // 17
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYFULLSCREEN)+': SM_CYFULLSCREEN';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYFULLSCREEN)));
      li.SubItems.Add('Height of the client area for a full-screen window on the primary display monitor');
      pb.Position:=pb.Position+1;

      // 18
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYKANJIWINDOW)+': SM_CYKANJIWINDOW';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYKANJIWINDOW)));
      li.SubItems.Add('For double byte character set versions of the system, this is the height of the Kanji window at the bottom of the screen');
      pb.Position:=pb.Position+1;

      // 19
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_MOUSEPRESENT)+': SM_MOUSEPRESENT';
      if GetSystemMetrics(SM_MOUSEPRESENT)=0 then
         li.SubItems.Add('False')
      else
         li.SubItems.Add('True');
      li.SubItems.Add('Detect if mouse is present');
      pb.Position:=pb.Position+1;

      // 20
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYVSCROLL)+': SM_CYVSCROLL';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYVSCROLL)));
      li.SubItems.Add('Height of the arrow bitmap on a vertical scroll bar');
      pb.Position:=pb.Position+1;

      // 21
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXHSCROLL)+': SM_CXHSCROLL';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXHSCROLL)));
      li.SubItems.Add('Width of the arrow bitmap on a horizontal scroll bar');
      pb.Position:=pb.Position+1;

      // 22
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_DEBUG)+': SM_DEBUG';
      if GetSystemMetrics(SM_DEBUG)=0 then
         li.SubItems.Add('Not installed')
      else
         li.SubItems.Add('Installed');
      li.SubItems.Add('non-zero if the debug version of User.exe is installed');
      pb.Position:=pb.Position+1;

      // 23
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_SWAPBUTTON)+': SM_SWAPBUTTON';
      if GetSystemMetrics(SM_SWAPBUTTON)=0 then
         li.SubItems.Add('False')
      else
         li.SubItems.Add('True');
      li.SubItems.Add('Left and right mouse buttons are swapped');
      pb.Position:=pb.Position+1;

      // 28
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXMIN)+': SM_CXMIN';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXMIN)));
      li.SubItems.Add('Minimum width of a window');
      pb.Position:=pb.Position+1;

      // 29
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYMIN)+': SM_CYMIN';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYMIN)));
      li.SubItems.Add('Minimum height of a window');
      pb.Position:=pb.Position+1;

      // 30
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXSIZE)+': SM_CXSIZE';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXSIZE)));
      li.SubItems.Add('Width of a button in a window caption or title bar');
      pb.Position:=pb.Position+1;

      // 31
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYSIZE)+': SM_CYSIZE';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYSIZE)));
      li.SubItems.Add('Height of a button in a window caption or title bar');
      pb.Position:=pb.Position+1;

      // 32 = SM_CXSIZEFRAME
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXFRAME)+': SM_CXFRAME';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXFRAME)));
      li.SubItems.Add('Thickness of the sizing border around the perimeter of a window that can be resized');
      pb.Position:=pb.Position+1;

      // 33 = SM_CYSIZEFRAME
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYFRAME)+': SM_CYFRAME';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYFRAME)));
      li.SubItems.Add('Thickness of the sizing border around the perimeter of a window that can be resized');
      pb.Position:=pb.Position+1;

      // 34
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXMINTRACK)+': SM_CXMINTRACK';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXMINTRACK)));
      li.SubItems.Add('Minimum tracking width of a window');
      pb.Position:=pb.Position+1;

      // 35
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYMINTRACK)+': SM_CYMINTRACK';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYMINTRACK)));
      li.SubItems.Add('Minimum tracking height of a window');
      pb.Position:=pb.Position+1;

      // 36
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXDOUBLECLK)+': SM_CXDOUBLECLK';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXDOUBLECLK)));
      li.SubItems.Add('Width of the rectangle around the location of a first click in a double-click sequence');
      pb.Position:=pb.Position+1;

      // 37
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYDOUBLECLK)+': SM_CYDOUBLECLK';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYDOUBLECLK)));
      li.SubItems.Add('Height of the rectangle around the location of a first click in a double-click sequence');
      pb.Position:=pb.Position+1;

      // 38
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXICONSPACING)+': SM_CXICONSPACING';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXICONSPACING)));
      li.SubItems.Add('Width of a grid cell for items in large icon view');
      pb.Position:=pb.Position+1;

      // 40
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_MENUDROPALIGNMENT)+': SM_MENUDROPALIGNMENT';
      if GetSystemMetrics(SM_MENUDROPALIGNMENT)=0 then
         li.SubItems.Add('left-aligned')
      else
         li.SubItems.Add('right-aligned');
      li.SubItems.Add('drop-down menus alignment');
      pb.Position:=pb.Position+1;

      // 41
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_PENWINDOWS)+': SM_PENWINDOWS';
      if GetSystemMetrics(SM_PENWINDOWS)=0 then
         li.SubItems.Add('Unistalled')
      else
         li.SubItems.Add('Installed');
      li.SubItems.Add('Pen computing extensions ');
      pb.Position:=pb.Position+1;

      // 42
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_DBCSENABLED)+': SM_DBCSENABLED';
      if GetSystemMetrics(SM_DBCSENABLED)=0 then
         li.SubItems.Add('DBCS Disabled')
      else
         li.SubItems.Add('DBCS Enabled');
      li.SubItems.Add('non-zero if User32.dll supports DBCS');
      pb.Position:=pb.Position+1;

      // 43
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CMOUSEBUTTONS)+': SM_CMOUSEBUTTONS';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CMOUSEBUTTONS)));
      li.SubItems.Add('Number of buttons on a mouse');
      pb.Position:=pb.Position+1;

      // 44
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_SECURE)+': SM_SECURE';
      if GetSystemMetrics(SM_SECURE)=0 then
         li.SubItems.Add('Disabled')
      else
         li.SubItems.Add('Enabled');
      li.SubItems.Add('...');
      pb.Position:=pb.Position+1;

      // 45
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXEDGE)+': SM_CXEDGE';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXEDGE)));
      li.SubItems.Add('Width of a 3-D border');
      pb.Position:=pb.Position+1;

      // 46
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYEDGE)+': SM_CYEDGE';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYEDGE)));
      li.SubItems.Add('Height of a 3-D border');
      pb.Position:=pb.Position+1;

      // 47
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXMINSPACING)+': SM_CXMINSPACING';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXMINSPACING)));
      li.SubItems.Add('Width of a grid cell for a minimized window');
      pb.Position:=pb.Position+1;

      // 48
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYMINSPACING)+': SM_CYMINSPACING';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYMINSPACING)));
      li.SubItems.Add('Height of a grid cell for a minimized window');
      pb.Position:=pb.Position+1;

      // 49
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXSMICON)+': SM_CXSMICON';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXSMICON)));
      li.SubItems.Add('Recommended width of a small icon');
      pb.Position:=pb.Position+1;

      // 50
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYSMICON)+': SM_CYSMICON';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYSMICON)));
      li.SubItems.Add('Recommended height of a small icon');
      pb.Position:=pb.Position+1;

      // 51
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYSMCAPTION)+': SM_CYSMCAPTION';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYSMCAPTION)));
      li.SubItems.Add('Height of a small caption');
      pb.Position:=pb.Position+1;

      // 52
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXSMSIZE)+': SM_CXSMSIZE';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXSMSIZE)));
      li.SubItems.Add('Width of small caption buttons');
      pb.Position:=pb.Position+1;

      // 53
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYSMSIZE)+': SM_CYSMSIZE';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYSMSIZE)));
      li.SubItems.Add('Height of small caption buttons');
      pb.Position:=pb.Position+1;

      // 54
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXMENUSIZE)+': SM_CXMENUSIZE';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXMENUSIZE)));
      li.SubItems.Add('Width of menu bar buttons');
      pb.Position:=pb.Position+1;

      // 55
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYMENUSIZE)+': SM_CYMENUSIZE';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYMENUSIZE)));
      li.SubItems.Add('Height of menu bar buttons');
      pb.Position:=pb.Position+1;

      // 56
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_ARRANGE)+': SM_ARRANGE';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_ARRANGE)));
      li.SubItems.Add('Flags that specify how the system arranged minimized windows');
      pb.Position:=pb.Position+1;

      // 57
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXMINIMIZED)+': SM_CXMINIMIZED';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXMINIMIZED)));
      li.SubItems.Add('Width of a minimized window');
      pb.Position:=pb.Position+1;

      // 58
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYMINIMIZED)+': SM_CYMINIMIZED';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYMINIMIZED)));
      li.SubItems.Add('Height of a minimized window');
      pb.Position:=pb.Position+1;

      // 59
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXMAXTRACK)+': SM_CXMAXTRACK';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXMAXTRACK)));
      li.SubItems.Add('Default maximum width of a window that has a caption and sizing borders');
      pb.Position:=pb.Position+1;

      // 60
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYMAXTRACK)+': SM_CYMAXTRACK';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYMAXTRACK)));
      li.SubItems.Add('Default maximum height of a window that has a caption and sizing borders');
      pb.Position:=pb.Position+1;

      // 61
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXMAXIMIZED)+': SM_CXMAXIMIZED';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXMAXIMIZED)));
      li.SubItems.Add('Default width of a maximized top-level window on the primary display monitor');
      pb.Position:=pb.Position+1;

      // 62
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYMAXIMIZED)+': SM_CYMAXIMIZED';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYMAXIMIZED)));
      li.SubItems.Add('Default height of a maximized top-level window on the primary display monitor');
      pb.Position:=pb.Position+1;

      // 63
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_NETWORK)+': SM_NETWORK';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_NETWORK)));
      li.SubItems.Add('The least significant bit is set if a network is present; otherwise, it is cleared. The other bits are reserved for future use');
      pb.Position:=pb.Position+1;

      // 67
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CLEANBOOT)+': SM_CLEANBOOT';
      case GetSystemMetrics(SM_CLEANBOOT) of
         0: li.SubItems.Add('Normal boot');
         1: li.SubItems.Add('Fail-safe boot');
         2: li.SubItems.Add('Fail-safe with network boot');
      end;
      li.SubItems.Add('Specifies how the system is started');
      pb.Position:=pb.Position+1;

      // 68
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXDRAG)+': SM_CXDRAG';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXDRAG)));
      li.SubItems.Add('Number of pixels on either side of a mouse-down point that the mouse pointer can move before a drag operation begins');
      pb.Position:=pb.Position+1;

      // 69
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYDRAG)+': SM_CYDRAG';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYDRAG)));
      li.SubItems.Add('Number of pixels above and below a mouse-down point that the mouse pointer can move before a drag operation begins');
      pb.Position:=pb.Position+1;

      // 70
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_SHOWSOUNDS)+': SM_SHOWSOUNDS';
      if GetSystemMetrics(SM_SHOWSOUNDS)=0 then
         li.SubItems.Add('Disabled')
      else
         li.SubItems.Add('Enabled');
      li.SubItems.Add('');
      pb.Position:=pb.Position+1;

      // 71
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXMENUCHECK)+': SM_CXMENUCHECK';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXMENUCHECK)));
      li.SubItems.Add('Width of the default menu check-mark bitmap');
      pb.Position:=pb.Position+1;

      // 72
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYMENUCHECK)+': SM_CYMENUCHECK';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYMENUCHECK)));
      li.SubItems.Add('Height of the default menu check-mark bitmap');
      pb.Position:=pb.Position+1;

      // 73
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_SLOWMACHINE)+': SM_SLOWMACHINE';
      if GetSystemMetrics(SM_SLOWMACHINE)=0 then
         li.SubItems.Add('False')
      else
         li.SubItems.Add('True');
      li.SubItems.Add('computer has a low-end (slow) processor');
      pb.Position:=pb.Position+1;

      // 74
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_MIDEASTENABLED)+': SM_MIDEASTENABLED';
      if GetSystemMetrics(SM_MIDEASTENABLED)=0 then
         li.SubItems.Add('Disabled')
      else
         li.SubItems.Add('Enabled');
      li.SubItems.Add('Hebrew and Arabic languages');
      pb.Position:=pb.Position+1;

      // 75
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_MOUSEWHEELPRESENT)+': SM_MOUSEWHEELPRESENT';
      if GetSystemMetrics(SM_MOUSEWHEELPRESENT)=0 then
         li.SubItems.Add('False')
      else
         li.SubItems.Add('True');
      li.SubItems.Add('Mouse has a vertical scroll wheel installed');
      pb.Position:=pb.Position+1;

      // 76
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_XVIRTUALSCREEN)+': SM_XVIRTUALSCREEN';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_XVIRTUALSCREEN)));
      li.SubItems.Add('The coordinates for the left side of the virtual screen. The virtual screen is the bounding rectangle of all display monitors');
      pb.Position:=pb.Position+1;

      // 77
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_YVIRTUALSCREEN)+': SM_YVIRTUALSCREEN';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_YVIRTUALSCREEN)));
      li.SubItems.Add('The coordinates for the top of the virtual screen. The virtual screen is the bounding rectangle of all display monitors');
      pb.Position:=pb.Position+1;

      // 78
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXVIRTUALSCREEN)+': SM_CXVIRTUALSCREEN';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXVIRTUALSCREEN)));
      li.SubItems.Add('Width of the virtual screen');
      pb.Position:=pb.Position+1;

      // 79
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYVIRTUALSCREEN)+': SM_CYVIRTUALSCREEN';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYVIRTUALSCREEN)));
      li.SubItems.Add('Height of the virtual screen');
      pb.Position:=pb.Position+1;

      // 80
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CMONITORS)+': SM_CMONITORS';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CMONITORS)));
      li.SubItems.Add('Width of the virtual screen');
      pb.Position:=pb.Position+1;

      // 81
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_SAMEDISPLAYFORMAT)+': SM_SAMEDISPLAYFORMAT';
      if GetSystemMetrics(SM_SAMEDISPLAYFORMAT)=0 then
         li.SubItems.Add('False')
      else
         li.SubItems.Add('True');
      li.SubItems.Add('All the display monitors have the same color format');
      pb.Position:=pb.Position+1;

      // 82
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_IMMENABLED)+': SM_IMMENABLED';
      if GetSystemMetrics(SM_IMMENABLED)=0 then
         li.SubItems.Add('Disabled')
      else
         li.SubItems.Add('Enabled ('+IntToStr(i)+')');
      li.SubItems.Add('Input Method Manager/Input Method Editor features ~ system is ready to use a Unicode-based IME on a Unicode application');
      pb.Position:=pb.Position+1;

      // 83
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CXFOCUSBORDER)+': SM_CXFOCUSBORDER';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CXFOCUSBORDER)));
      li.SubItems.Add('Width of the left and right edges of the focus rectangle that the DrawFocusRect draws');
      pb.Position:=pb.Position+1;

      // 84
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:=IntToStr(SM_CYFOCUSBORDER)+': SM_CYFOCUSBORDER';
      li.SubItems.Add(IntToStr(GetSystemMetrics(SM_CYFOCUSBORDER)));
      li.SubItems.Add('Height of the top and bottom edges of the focus rectangle drawn by DrawFocusRect');
      pb.Position:=pb.Position+1;

      // 86 = SM_TABLETPC

      // 87 = SM_MEDIACENTER

      // 88 = SM_STARTER

      // 89 = SM_SERVERR2

      // 91
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='91: SM_MOUSEHORIZONTALWHEELPRESENT';
      if GetSystemMetrics(91)=0 then
         li.SubItems.Add('False')
      else
         li.SubItems.Add('True');
      li.SubItems.Add('Mouse has a horizontal scroll wheel installed');
      pb.Position:=pb.Position+1;

      // 92
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='92: SM_CXPADDEDBORDER';
      li.SubItems.Add(IntToStr(GetSystemMetrics(92)));
      li.SubItems.Add('Amount of border padding for captioned windows');
      pb.Position:=pb.Position+1;

      // 94
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='94: SM_DIGITIZER';
      case GetSystemMetrics(94) of
         NID_NOT_STARTED:      li.SubItems.Add('Service not started');
         NID_INTEGRATED_TOUCH: li.SubItems.Add('device has an integrated touch digitizer');
         NID_EXTERNAL_TOUCH:   li.SubItems.Add('device has an external touch digitizer');
         NID_INTEGRATED_PEN:   li.SubItems.Add('device has an integrated pen digitizer');
         NID_EXTERNAL_PEN:     li.SubItems.Add('device has an external pen digitizer');
         NID_MULTI_INPUT:      li.SubItems.Add('device supports multiple sources of digitizer input');
         NID_READY:            li.SubItems.Add('device is ready to receive digitizer input');
      end;
      li.SubItems.Add('non-zero if the current operating system is Windows 7 or Windows Server 2008 R2 and the Tablet PC Input service is started');
      pb.Position:=pb.Position+1;

      // 95
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='95: SM_MAXIMUMTOUCHES';
      li.SubItems.Add(IntToStr(GetSystemMetrics(95)));
      li.SubItems.Add('maximum number of contacts supported by every digitizer in the system');
      pb.Position:=pb.Position+1;

      // $1000
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='$1000: SM_REMOTESESSION';
      if GetSystemMetrics($1000)=0 then
         li.SubItems.Add('False')
      else
         li.SubItems.Add('True');
      li.SubItems.Add('If the calling process is associated with a Terminal Services client session, the return value is nonzero');
      pb.Position:=pb.Position+1;

      // $2000
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='$2000: SM_SHUTTINGDOWN';
      if GetSystemMetrics($2000)=0 then
         li.SubItems.Add('False')
      else
         li.SubItems.Add('True');
      li.SubItems.Add('Current session is shutting down');
      pb.Position:=pb.Position+1;

      // $2001
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='$2001: SM_REMOTECONTROL';
      if GetSystemMetrics($2001)=0 then
         li.SubItems.Add('False')
      else
         li.SubItems.Add('True');
      li.SubItems.Add('current session is remotely controlled (only in Terminal Services environment)');
      pb.Position:=pb.Position+1;
   end
   //---------------------------------------------------------------------------
   else if item='OS\System Info' then
   begin
      pb.Max:=9;
      lv.Clear;
      lv.Columns.Items[0].Width:=200;
      lv.Columns.Items[1].Width:=100;
      lv.Columns.Items[2].Width:=0;
      GetSystemInfo(si);

      // http://msdn.microsoft.com/en-us/library/ms724381(VS.85).aspx
      // http://msdn.microsoft.com/en-us/library/ms724958(VS.85).aspx
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='OEM ID';
      li.SubItems.Add(IntToStr(si.dwOemId));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Processor Architecture';
      case si.wProcessorArchitecture of
         PROCESSOR_ARCHITECTURE_INTEL:   li.SubItems.Add('x86');
         PROCESSOR_ARCHITECTURE_IA64:    li.SubItems.Add('Intel Itanium Processor Family');
         PROCESSOR_ARCHITECTURE_AMD64:   li.SubItems.Add('x64 (AMD or Intel)');
         PROCESSOR_ARCHITECTURE_UNKNOWN: li.SubItems.Add('Unknown');
      end;
      pb.Position:=pb.Position+1;

//      si.wReserved

      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Page Size';
      li.SubItems.Add(IntToStr(si.dwPageSize));
      pb.Position:=pb.Position+1;

//   li:=lv.Items.Add;
//   li.Caption:='Max App Address';
//   li.SubItems.Add(IntToStr(si.lpMaximumApplicationAddress));

//   li:=lv.Items.Add;
//   li.Caption:='Min App Address';
//   li.SubItems.Add(IntToStr(si.lpMinimumApplicationAddress));

      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Active Processor Mask';
      li.SubItems.Add(IntToStr(si.dwActiveProcessorMask));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Number of processors';
      li.SubItems.Add(IntToStr(si.dwNumberOfProcessors));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Processors type';
      case si.dwProcessorType of
         PROCESSOR_INTEL_386:     li.SubItems.Add('386');
         PROCESSOR_INTEL_486:     li.SubItems.Add('486');
         PROCESSOR_INTEL_PENTIUM: li.SubItems.Add('Pentium');
         PROCESSOR_INTEL_IA64:    li.SubItems.Add('IA64');
         PROCESSOR_AMD_X8664:     li.SubItems.Add('x86 x64');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Allocation Granularity';
      li.SubItems.Add(IntToStr(si.dwAllocationGranularity));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Processor level';
      li.SubItems.Add(IntToStr(si.wProcessorLevel));
       pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Processor Revision';
      li.SubItems.Add(IntToStr(si.wProcessorRevision));
      pb.Position:=pb.Position+1;
   end
   //---------------------------------------------------------------------------
   else if item='Hardware\BIOS' then
   begin
      pb.Max:=42;
      lv.Clear;
      lv.Columns.Items[0].Width:=200;
      lv.Columns.Items[1].Width:=400;
      lv.Columns.Items[2].Width:=0;
      regKey:=TRegistry.Create;
      regKey.RootKey:=HKEY_LOCAL_MACHINE;
      regKey.OpenKeyReadOnly('HARDWARE\DESCRIPTION\System\BIOS');
      CoInitialize(nil);

      li:=lv.Items.Add;
      li.ImageIndex:=0;
      li.Caption:='Base Board Manufacturer';
      li.SubItems.Add(regKey.ReadString('BaseBoardManufacturer'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=0;
      li.Caption:='Base Board Product';
      li.SubItems.Add(regKey.ReadString('BaseBoardProduct'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=0;
      li.Caption:='Base Board Version';
      li.SubItems.Add(regKey.ReadString('BaseBoardVersion'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=0;
      li.Caption:='BIOS Major Release';
      li.SubItems.Add(IntToStr(regKey.ReadInteger('BiosMajorRelease')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=0;
      li.Caption:='BIOS Minor Release';
      li.SubItems.Add(IntToStr(regKey.ReadInteger('BiosMinorRelease')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=0;
      li.Caption:='BIOSReleaseDate';
      li.SubItems.Add(regKey.ReadString('BIOSReleaseDate'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=0;
      li.Caption:='BIOS Vendor';
      li.SubItems.Add(regKey.ReadString('BIOSVendor'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=0;
      li.Caption:='BIOS Version';
      li.SubItems.Add(regKey.ReadString('BIOSVersion'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=0;
      li.Caption:='EC Firmware Major Release';
      li.SubItems.Add(IntToStr(regKey.ReadInteger('ECFirmwareMajorRelease')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=0;
      li.Caption:='EC Firmware Minor Release';
      li.SubItems.Add(IntToStr(regKey.ReadInteger('ECFirmwareMinorRelease')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=0;
      li.Caption:='System Family';
      li.SubItems.Add(regKey.ReadString('SystemFamily'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=0;
      li.Caption:='System Manufacturer';
      li.SubItems.Add(regKey.ReadString('SystemManufacturer'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=0;
      li.Caption:='System Product Name';
      li.SubItems.Add(regKey.ReadString('SystemProductName'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=0;
      li.Caption:='System SKU';
      li.SubItems.Add(regKey.ReadString('SystemSKU'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=0;
      li.Caption:='System Version';
      li.SubItems.Add(regKey.ReadString('SystemVersion'));
      pb.Position:=pb.Position+1;

      // array???
      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='BIOS Characteristics';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','BiosCharacteristics'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='BIOS Version';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','BIOSVersion'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Build Number';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','BuildNumber'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Caption';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','Caption'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Code Set';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','CodeSet'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Current Language';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','CurrentLanguage'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Description';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','Description'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Identification Code';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','IdentificationCode'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Installable Languages';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','InstallableLanguages'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Install Date';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','InstallDate'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Language Edition';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','LanguageEdition'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='List Of Languages';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','ListOfLanguages'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Manufacturer';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','Manufacturer'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','Name'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Other Target OS';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','OtherTargetOS'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Primary BIOS';
      if WMI_ReadBoolean(1, machine,'root\cimv2', 'Win32_BIOS','PrimaryBIOS') then
         li.SubItems.Add('Yes')
      else
         li.SubItems.Add('No');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Release Date';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','ReleaseDate'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Serial Number';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','SerialNumber'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='SMBIOS BIOS Version';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','SMBIOSBIOSVersion'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='SMBIOS Major Version';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','SMBIOSMajorVersion'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='SMBIOS Minor Version';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','SMBIOSMinorVersion'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='SMBIOS Present';
      if WMI_ReadBoolean(1, machine,'root\cimv2', 'Win32_BIOS','SMBIOSPresent') then
         li.SubItems.Add('Yes')
      else
         li.SubItems.Add('No');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Software Element ID';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','SoftwareElementID'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Software Element State';
      case WMI_ReadInteger(1, machine,'root\cimv2', 'Win32_BIOS','SoftwareElementState') of
         0: li.SubItems.Add('Deployable');
         1: li.SubItems.Add('Installable');
         2: li.SubItems.Add('Executable');
         3: li.SubItems.Add('Running');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Status';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','Status'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Target Operating System';
      case WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_BIOS','TargetOperatingSystem') of
         0:  li.SubItems.Add('Unknown');
         1:  li.SubItems.Add('Other');
         2:  li.SubItems.Add('MACROS');
         3:  li.SubItems.Add('ATTUNIX');
         4:  li.SubItems.Add('DGUX');
         5:  li.SubItems.Add('DECNT');
         6:  li.SubItems.Add('Digital UNIX');
         7:  li.SubItems.Add('OpenVMS');
         8:  li.SubItems.Add('HPUX');
         9:  li.SubItems.Add('AIX');
         10: li.SubItems.Add('MVS');
         11: li.SubItems.Add('OS400');
         12: li.SubItems.Add('OS/2');
         13: li.SubItems.Add('JavaVM');
         14: li.SubItems.Add('MSDOS');
         15: li.SubItems.Add('WIN3x');
         16: li.SubItems.Add('WIN95');
         17: li.SubItems.Add('WIN98');
         18: li.SubItems.Add('WINNT');
         19: li.SubItems.Add('WINCE');
         20: li.SubItems.Add('NCR3000');
         21: li.SubItems.Add('NetWare');
         22: li.SubItems.Add('OSF');
         23: li.SubItems.Add('DC/OS');
         24: li.SubItems.Add('Reliant UNIX');
         25: li.SubItems.Add('SCO UnixWare');
         26: li.SubItems.Add('SCO OpenServer');
         27: li.SubItems.Add('Sequent');
         28: li.SubItems.Add('IRIX');
         29: li.SubItems.Add('Solaris');
         30: li.SubItems.Add('SunOS');
         31: li.SubItems.Add('U6000');
         32: li.SubItems.Add('ASERIES');
         33: li.SubItems.Add('TandemNSK');
         34: li.SubItems.Add('TandemNT');
         35: li.SubItems.Add('BS2000');
         36: li.SubItems.Add('LINUX');
         37: li.SubItems.Add('Lynx');
         38: li.SubItems.Add('XENIX');
         39: li.SubItems.Add('VM/ESA');
         40: li.SubItems.Add('Interactive UNIX');
         41: li.SubItems.Add('BSDUNIX');
         42: li.SubItems.Add('FreeBSD');
         43: li.SubItems.Add('NetBSD');
         44: li.SubItems.Add('GNU Hurd');
         45: li.SubItems.Add('OS9');
         46: li.SubItems.Add('MACH Kernel');
         47: li.SubItems.Add('Inferno');
         48: li.SubItems.Add('QNX');
         49: li.SubItems.Add('EPOC');
         50: li.SubItems.Add('IxWorks');
         51: li.SubItems.Add('VxWorks');
         52: li.SubItems.Add('MiNT');
         53: li.SubItems.Add('BeOS');
         54: li.SubItems.Add('HP MPE');
         55: li.SubItems.Add('NextStep');
         56: li.SubItems.Add('PalmPilot');
         57: li.SubItems.Add('Rhapsody');
         58: li.SubItems.Add('Windows 2000');
         59: li.SubItems.Add('Dedicated');
         60: li.SubItems.Add('VSE');
         61: li.SubItems.Add('TPF');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Version';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BIOS','Version'));
      pb.Position:=pb.Position+1;

      regKey.CloseKey;
      regKey.Free;
   end
   //---------------------------------------------------------------------------
   else if item='Hardware\CPU' then
   begin
      pb.Max:=50;
      lv.Clear;
      lv.Columns.Items[0].Width:=200;
      lv.Columns.Items[1].Width:=400;
      lv.Columns.Items[2].Width:=0;
      CoInitialize(nil);

      li:=lv.Items.Add;
      li.ImageIndex:=2;
      li.Caption:='Speed';
      li.SubItems.Add(FloatToStr(GetCPUSpeed)+' MHz');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='';

      // http://msdn.microsoft.com/en-us/library/aa394373(VS.85).aspx
      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Address Width';
      li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_Processor','AddressWidth')+' bit');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Architecture';
      case WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_Processor','Architecture') of
         0: li.SubItems.Add('x86');
         1: li.SubItems.Add('MIPS');
         2: li.SubItems.Add('Alpha');
         3: li.SubItems.Add('PowerPC');
         6: li.SubItems.Add('Intel Itanium Processor Family (IPF)');
         9: li.SubItems.Add('x64');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Availability';
      li.SubItems.Add(wmiAvailability(WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_Processor','Availability')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Caption';
      li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_Processor','Caption'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Config Manager Error Code';
      li.SubItems.Add(wmiConfigManagerErrorCode(WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_Processor','ConfigManagerErrorCode')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Config Manager User Config';
      if WMI_ReadBoolean(i,machine, 'root\cimv2', 'Win32_Processor','ConfigManagerUserConfig') then
         li.SubItems.Add('True')
      else
         li.SubItems.Add('False');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='CPU Status';
      case WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_Processor','CpuStatus') of
         0: li.SubItems.Add('Unknown');
         1: li.SubItems.Add('CPU Enabled');
         2: li.SubItems.Add('CPU Disabled by User via BIOS Setup');
         3: li.SubItems.Add('CPU Disabled by BIOS (POST Error)');
         4: li.SubItems.Add('CPU Is Idle');
         5: li.SubItems.Add('Reserved');
         6: li.SubItems.Add('Reserved');
         7: li.SubItems.Add('Other');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Creation Class Name';
      li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_Processor','CreationClassName'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Current Clock Speed';
      li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_Processor','CurrentClockSpeed')+' MHz');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Current Voltage';
      li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_Processor','CurrentVoltage'));
      pb.Position:=pb.Position+1;

      {
      Qualifiers: Units (tenth-Volts)
      Voltage of the processor. If the eighth bit is set, bits 0-6 contain the voltage multiplied by 10.
      If the eighth bit is not set, then the bit setting in VoltageCaps represents the voltage value.
      CurrentVoltage is only set when SMBIOS designates a voltage value.
      Example: Value for a processor voltage of 1.8 volts is 0x12 (1.8 x 10).
      }

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Data Width';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','DataWidth'+' bit'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Description';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','Description'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Device ID';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','DeviceID'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Error Cleared';
      if WMI_ReadBoolean(1,machine, 'root\cimv2', 'Win32_Processor','ErrorCleared') then
         li.SubItems.Add('Yes')
      else
         li.SubItems.Add('No');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Error Description';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','ErrorDescription'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='External clock frequency';
      tmpI:=WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_Processor','ExtClock');
      if tmpI=0 then
         tmpS:='frequency is unknown'
      else
         tmpS:=IntToStr(tmpI)+' MHz';
      li.SubItems.Add(tmpS);
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Family';
      case WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_Processor','Family') of
         1:   li.SubItems.Add('Other');
         2:   li.SubItems.Add('Unknown');
         3:   li.SubItems.Add('8086');
         4:   li.SubItems.Add('80286');
         5:   li.SubItems.Add('Intel386 Processor');
         6:   li.SubItems.Add('Intel486 Processor');
         7:   li.SubItems.Add('8087');
         8:   li.SubItems.Add('80287');
         9:   li.SubItems.Add('80387');
         10:  li.SubItems.Add('80487');
         11:  li.SubItems.Add('Pentium Brand');
         12:  li.SubItems.Add('Pentium Pro');
         13:  li.SubItems.Add('Pentium II');
         14:  li.SubItems.Add('Pentium Processor with MMX Technology');
         15:  li.SubItems.Add('Celeron');
         16:  li.SubItems.Add('Pentium II Xeon');
         17:  li.SubItems.Add('Pentium III');
         18:  li.SubItems.Add('M1 Family');
         19:  li.SubItems.Add('M2 Family');
         24:  li.SubItems.Add('AMD Duron Processor Family');
         25:  li.SubItems.Add('K5 Family');
         26:  li.SubItems.Add('K6 Family');
         27:  li.SubItems.Add('K6-2');
         28:  li.SubItems.Add('K6-3');
         29:  li.SubItems.Add('AMD Athlon÷ Processor Family');
         30:  li.SubItems.Add('AMD2900 Family');
         31:  li.SubItems.Add('K6-2+');
         32:  li.SubItems.Add('Power PC Family');
         33:  li.SubItems.Add('Power PC 601');
         34:  li.SubItems.Add('Power PC 603');
         35:  li.SubItems.Add('Power PC 603+');
         36:  li.SubItems.Add('Power PC 604');
         37:  li.SubItems.Add('Power PC 620');
         38:  li.SubItems.Add('Power PC X704');
         39:  li.SubItems.Add('Power PC 750');
         48:  li.SubItems.Add('Alpha Family');
         49:  li.SubItems.Add('Alpha 21064');
         50:  li.SubItems.Add('Alpha 21066');
         51:  li.SubItems.Add('Alpha 21164');
         52:  li.SubItems.Add('Alpha 21164PC');
         53:  li.SubItems.Add('Alpha 21164a');
         54:  li.SubItems.Add('Alpha 21264');
         55:  li.SubItems.Add('Alpha 21364');
         64:  li.SubItems.Add('MIPS Family');
         65:  li.SubItems.Add('MIPS R4000');
         66:  li.SubItems.Add('MIPS R4200');
         67:  li.SubItems.Add('MIPS R4400');
         68:  li.SubItems.Add('MIPS R4600');
         69:  li.SubItems.Add('MIPS R10000');
         80:  li.SubItems.Add('SPARC Family');
         81:  li.SubItems.Add('SuperSPARC');
         82:  li.SubItems.Add('microSPARC II');
         83:  li.SubItems.Add('microSPARC IIep');
         84:  li.SubItems.Add('UltraSPARC');
         85:  li.SubItems.Add('UltraSPARC II');
         86:  li.SubItems.Add('UltraSPARC IIi');
         87:  li.SubItems.Add('UltraSPARC III');
         88:  li.SubItems.Add('UltraSPARC IIIi');
         96:  li.SubItems.Add('68040');
         97:  li.SubItems.Add('68xxx Family');
         98:  li.SubItems.Add('68000');
         99:  li.SubItems.Add('68010');
         100: li.SubItems.Add('68020');
         101: li.SubItems.Add('68030');
         112: li.SubItems.Add('Hobbit Family');
         120: li.SubItems.Add('Crusoe TM5000 Family');
         121: li.SubItems.Add('Crusoe TM3000 Family');
         122: li.SubItems.Add('Efficeon TM8000 Family');
         128: li.SubItems.Add('Weitek');
         130: li.SubItems.Add('Itanium Processor');
         131: li.SubItems.Add('AMD Athlon 64 Processor Famiily');
         132: li.SubItems.Add('AMD Opteron Processor Family');
         144: li.SubItems.Add('PA-RISC Family');
         145: li.SubItems.Add('PA-RISC 8500');
         146: li.SubItems.Add('PA-RISC 8000');
         147: li.SubItems.Add('PA-RISC 7300LC');
         148: li.SubItems.Add('PA-RISC 7200');
         149: li.SubItems.Add('PA-RISC 7100LC');
         150: li.SubItems.Add('PA-RISC 7100');
         160: li.SubItems.Add('V30 Family');
         176: li.SubItems.Add('Pentium III Xeon Processor');
         177: li.SubItems.Add('Pentium III Processor with Intel SpeedStep Technology');
         178: li.SubItems.Add('Pentium 4');
         179: li.SubItems.Add('Intel Xeon');
         180: li.SubItems.Add('AS400 Family');
         181: li.SubItems.Add('Intel Xeon Processor MP');
         182: li.SubItems.Add('AMD Athlon XP Family');
         183: li.SubItems.Add('AMD Athlon MP Family');
         184: li.SubItems.Add('Intel Itanium 2');
         185: li.SubItems.Add('Intel Pentium M Processor');
         190: li.SubItems.Add('K7');
         200: li.SubItems.Add('IBM390 Family');
         201: li.SubItems.Add('G4');
         202: li.SubItems.Add('G5');
         203: li.SubItems.Add('G6');
         204: li.SubItems.Add('z/Architecture Base');
         250: li.SubItems.Add('i860');
         251: li.SubItems.Add('i960');
         260: li.SubItems.Add('SH-3');
         261: li.SubItems.Add('SH-4');
         280: li.SubItems.Add('ARM');
         281: li.SubItems.Add('StrongARM');
         300: li.SubItems.Add('6x86');
         301: li.SubItems.Add('MediaGX');
         302: li.SubItems.Add('MII');
         320: li.SubItems.Add('WinChip');
         350: li.SubItems.Add('DSP');
         500: li.SubItems.Add('Video Processor');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Install Date';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','InstallDate'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='L2 Cache Size';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','L2CacheSize')+' KB');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='L2 Cache Speed';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','L2CacheSpeed')+' MHz');
      pb.Position:=pb.Position+1;

      //Windows Server 2003, Windows XP, and Windows 2000:  This property is not available
      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='L3 Cache Size';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','L3CacheSize')+' KB');
      pb.Position:=pb.Position+1;

      //Windows Server 2003, Windows XP, and Windows 2000:  This property is not available
      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='L3 Cache Speed';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','L3CacheSpeed')+' MHz');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Last Error Code';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','LastErrorCode'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Level';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','Level'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Load Percentage';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','LoadPercentage')+'%');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Manufacturer';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','Manufacturer'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Max Clock Speed';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','MaxClockSpeed')+' MHz');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','Name'));
      pb.Position:=pb.Position+1;

      //Windows Server 2003, Windows XP, and Windows 2000:  This property is not available
      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Number Of Cores';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','NumberOfCores'));
      pb.Position:=pb.Position+1;

      //Windows Server 2003, Windows XP, and Windows 2000:  This property is not available
      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Number Of Logical Processors';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','NumberOfLogicalProcessors'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Other Family Description';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','OtherFamilyDescription'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='PNP Device ID';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','PNPDeviceID'));
      pb.Position:=pb.Position+1;

      // array???
      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Power Management Capabilities';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','PowerManagementCapabilities'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Power Management Supported';
      if WMI_ReadBoolean(1,machine, 'root\cimv2', 'Win32_Processor','PowerManagementSupported') then
         li.SubItems.Add('Enabled')
      else
         li.SubItems.Add('Disabled');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Processor ID';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','ProcessorId'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Processor Type';
      case WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_Processor','ProcessorType') of
         1: li.SubItems.Add('Other');
         2: li.SubItems.Add('Unknown');
         3: li.SubItems.Add('Central Processor');
         4: li.SubItems.Add('Math Processor');
         5: li.SubItems.Add('DSP Processor');
         6: li.SubItems.Add('Video Processor');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Revision';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','Revision'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Role';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','Role'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Socket Designation';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','SocketDesignation'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Status';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','Status'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Status Info';
      li.SubItems.Add(wmiStatusInfo(WMI_ReadInteger(1, machine,'root\cimv2', 'Win32_Processor','StatusInfo')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Stepping';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','Stepping'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='System Creation Class Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','SystemCreationClassName'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='System Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','SystemName'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Unique ID';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','UniqueId'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Upgrade Method';
      case WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_Processor','UpgradeMethod') of
         1:  li.SubItems.Add('Other');
         2:  li.SubItems.Add('Unknown');
         3:  li.SubItems.Add('Daughter Board');
         4:  li.SubItems.Add('ZIF Socket');
         5:  li.SubItems.Add('Replacement or Piggy Back');
         6:  li.SubItems.Add('None');
         7:  li.SubItems.Add('LIF Socket');
         8:  li.SubItems.Add('Slot 1');
         9:  li.SubItems.Add('Slot 2');
         10: li.SubItems.Add('370 Pin Socket');
         11: li.SubItems.Add('Slot A');
         12: li.SubItems.Add('Slot M');
         13: li.SubItems.Add('Socket 423');
         14: li.SubItems.Add('Socket A (Socket 462)');
         15: li.SubItems.Add('Socket 478');
         16: li.SubItems.Add('Socket 754');
         17: li.SubItems.Add('Socket 940');
         18: li.SubItems.Add('Socket 939');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Version';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_Processor','Version'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Voltage Caps';
      case WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_Processor','VoltageCaps') of
         1: li.SubItems.Add('5 volts');
         2: li.SubItems.Add('3.3 volts');
         4: li.SubItems.Add('2.9 volts');
      end;
      pb.Position:=pb.Position+1;
   end
   //---------------------------------------------------------------------------
   else if item='Hardware\CPU\Processor Features' then
   begin
      pb.Max:=15;
      lv.Clear;
      lv.Columns.Items[0].Width:=130;
      lv.Columns.Items[1].Width:=100;
      lv.Columns.Items[2].Width:=300;

      // http://msdn.microsoft.com/en-us/library/ms724482(VS.85).aspx

      // 0
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Floating-point precision';
      if IsProcessorFeaturePresent(PF_FLOATING_POINT_PRECISION_ERRATA) then
         li.SubItems.Add('Supported')
      else
         li.SubItems.Add('Not supported');
      li.SubItems.Add('Floating-point precision error');
      pb.Position:=pb.Position+1;

      // 1
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Floating-point Emu';
      if IsProcessorFeaturePresent(PF_FLOATING_POINT_EMULATED) then
         li.SubItems.Add('Emulated')
      else
         li.SubItems.Add('Not emulated');
      li.SubItems.Add('Floating-point operations are emulated using a software emulator');
      pb.Position:=pb.Position+1;

      // 2
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='cmpxchg';
      if IsProcessorFeaturePresent(PF_COMPARE_EXCHANGE_DOUBLE) then
         li.SubItems.Add('Supported')
      else
         li.SubItems.Add('Not supported');
      li.SubItems.Add('Atomic compare and exchange operation (cmpxchg)');
      pb.Position:=pb.Position+1;

      // 3
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='MMX';
      if IsProcessorFeaturePresent(PF_MMX_INSTRUCTIONS_AVAILABLE) then
         li.SubItems.Add('Supported')
      else
         li.SubItems.Add('Not supported');
      li.SubItems.Add('MMX instruction set');
      pb.Position:=pb.Position+1;

      // 6
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='SSE';
      if IsProcessorFeaturePresent(PF_XMMI_INSTRUCTIONS_AVAILABLE) then
         li.SubItems.Add('Supported')
      else
         li.SubItems.Add('Not supported');
      li.SubItems.Add('SSE instruction set');
      pb.Position:=pb.Position+1;

      // 7
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='3D-Now';
      if IsProcessorFeaturePresent(PF_3DNOW_INSTRUCTIONS_AVAILABLE) then
         li.SubItems.Add('Supported')
      else
         li.SubItems.Add('Not supported');
      li.SubItems.Add('3D-Now instruction set');
      pb.Position:=pb.Position+1;

      // 8
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='RDTSC';
      if IsProcessorFeaturePresent(PF_RDTSC_INSTRUCTION_AVAILABLE) then
         li.SubItems.Add('Available')
      else
         li.SubItems.Add('Not available');
      li.SubItems.Add('RDTSC instruction');
      pb.Position:=pb.Position+1;

      // 9
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='PAE';
      if IsProcessorFeaturePresent(PF_PAE_ENABLED) then
         li.SubItems.Add('Enabled')
      else
         li.SubItems.Add('Disabled');
      li.SubItems.Add('Physical Address Extension');
      pb.Position:=pb.Position+1;

      // 10
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='SSE2';
      if IsProcessorFeaturePresent(PF_XMMI64_INSTRUCTIONS_AVAILABLE) then
         li.SubItems.Add('Supported')
      else
         li.SubItems.Add('Not supported');
      li.SubItems.Add('SSE2 instruction set');
      pb.Position:=pb.Position+1;

      // 12
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='DEP';
      if IsProcessorFeaturePresent(PF_NX_ENABLED) then
         li.SubItems.Add('Supported')
      else
         li.SubItems.Add('Not supported');
      li.SubItems.Add('Data execution prevention');
      pb.Position:=pb.Position+1;

      // 13
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='SSE3';
      if IsProcessorFeaturePresent(PF_SSE3_INSTRUCTIONS_AVAILABLE) then
         li.SubItems.Add('Supported')
      else
         li.SubItems.Add('Not supported');
      li.SubItems.Add('SSE3 instruction set');
      pb.Position:=pb.Position+1;

      // 14
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='cmpxchg16b';
      if IsProcessorFeaturePresent(PF_COMPARE_EXCHANGE128) then
         li.SubItems.Add('Supported')
      else
         li.SubItems.Add('Not supported');
      li.SubItems.Add('Atomic compare and exchange 128-bit operation (cmpxchg16b)');
      pb.Position:=pb.Position+1;

      // 15
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='cmp8xchg16';
      if IsProcessorFeaturePresent(PF_COMPARE64_EXCHANGE128) then
         li.SubItems.Add('Supported')
      else
         li.SubItems.Add('Not supported');
      li.SubItems.Add('Atomic compare 64 and exchange 128-bit operation (cmp8xchg16)');
      pb.Position:=pb.Position+1;

      // 16
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Channels';
      if IsProcessorFeaturePresent(PF_CHANNELS_ENABLED) then
         li.SubItems.Add('Enabled')
      else
         li.SubItems.Add('Disabled');
      li.SubItems.Add('Processor channels');
      pb.Position:=pb.Position+1;

      // 17
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='XSAVE/XRSTOR';
      if IsProcessorFeaturePresent(PF_XSAVE_ENABLED) then
         li.SubItems.Add('Supported')
      else
         li.SubItems.Add('Not supported');
      li.SubItems.Add('XSAVE and XRSTOR instructions');
      pb.Position:=pb.Position+1;
   end
   //---------------------------------------------------------------------------
   else if item='Hardware\Devices\FDD' then
   begin
      pb.max:=29;
      CoInitialize(nil);
      lv.Clear;
      lv.Columns.Items[0].Width:=200;
      lv.Columns.Items[1].Width:=400;
      lv.Columns.Items[2].Width:=0;

      // http://msdn.microsoft.com/en-us/library/aa394149(VS.85).aspx
      // not finished
      countItems:=WMI_CountValues(machine,'root\cimv2', 'Win32_FloppyDrive','Caption');
      for i:=1 to countItems do
      begin
         li:=lv.Items.Add;
         li.ImageIndex:=-1;
         li.Caption:='';
         li.SubItems.Add('FDD #'+IntToStr(i)+' of '+IntToStr(countItems));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Availability';
         li.SubItems.Add(wmiAvailability(WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_FloppyDrive','Availability')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Capabilities';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','Capabilities'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Capability Descriptions';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','CapabilityDescriptions'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Caption';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','Caption'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Compression Method';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','CompressionMethod'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Config Manager User Config';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','ConfigManagerUserConfig'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='DefaultBlockSize';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','DefaultBlockSize'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Description';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','Description'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='DeviceID';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','DeviceID'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ErrorCleared';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','ErrorCleared'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ErrorDescription';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','ErrorDescription'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ErrorMethodology';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','ErrorMethodology'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='InstallDate';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','InstallDate'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='LastErrorCode';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','LastErrorCode'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Manufacturer';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','Manufacturer'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='MaxBlockSize';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','MaxBlockSize'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='MaxMediaSize';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','MaxMediaSize'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='MinBlockSize';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','MinBlockSize'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Name';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','Name'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='NeedsCleaning';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','NeedsCleaning'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='NumberOfMediaSupported';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','NumberOfMediaSupported'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='PNPDeviceID';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','PNPDeviceID'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='PowerManagementCapabilities';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','PowerManagementCapabilities'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='PowerManagementSupported';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','PowerManagementSupported'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Status';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','Status'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='StatusInfo';
         li.SubItems.Add(wmiStatusInfo(WMI_ReadInteger(i, machine,'root\cimv2', 'Win32_FloppyDrive','StatusInfo')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SystemName';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','SystemName'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='CreationClassName';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','CreationClassName'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SystemCreationClassName';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyDrive','SystemCreationClassName'));
         pb.Position:=pb.Position+1;

      end;
   end
   //---------------------------------------------------------------------------
   else if item='Hardware\Devices\FDD\Controller' then
   begin
      pb.max:=24;
      CoInitialize(nil);
      lv.Clear;
      lv.Columns.Items[0].Width:=200;
      lv.Columns.Items[1].Width:=400;
      lv.Columns.Items[2].Width:=0;

      // http://msdn.microsoft.com/en-us/library/aa394148(VS.85).aspx
      countItems:=WMI_CountValues(machine,'root\cimv2', 'Win32_FloppyController','Caption');
      if countItems=0 then
      //
      else
      begin
         for i:=1 to countItems do
         begin
            li:=lv.Items.Add;
            li.ImageIndex:=-1;
            li.Caption:='';
            li.SubItems.Add('FDD Controller #'+IntToStr(i)+' of '+IntToStr(countItems));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='Availability';
            li.SubItems.Add(wmiAvailability(WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_FloppyController','Availability')));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='Caption';
            li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyController','Caption'));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='Config Manager Error Code';
            li.SubItems.Add(wmiConfigManagerErrorCode(WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_FloppyController','ConfigManagerErrorCode')));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='Config Manager User Config';
            if WMI_ReadBoolean(i, machine,'root\cimv2', 'Win32_FloppyController','ConfigManagerUserConfig') then
               li.SubItems.Add('Yes')
            else
               li.SubItems.Add('No');
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='Description';
            li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyController','Description'));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='DeviceID';
            li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyController','DeviceID'));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='Error Cleared';
            if WMI_ReadBoolean(i, machine,'root\cimv2', 'Win32_FloppyController','ErrorCleared') then
               li.SubItems.Add('Yes')
            else
               li.SubItems.Add('No');
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='Error Description';
            li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyController','ErrorDescription'));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='Install Date';
            li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyController','InstallDate'));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='Last Error Code';
            li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyController','LastErrorCode'));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='Manufacturer';
            li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyController','Manufacturer'));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='Max Number Controlled';
            li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyController','MaxNumberControlled'));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='Name';
            li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyController','Name'));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='PNP Device ID';
            li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyController','PNPDeviceID'));
            pb.Position:=pb.Position+1;

            // ???
            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='Power Management Capabilities';
            li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyController','PowerManagementCapabilities'));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='Power Management Supported';
            if WMI_ReadBoolean(i, machine,'root\cimv2', 'Win32_FloppyController','PowerManagementSupported') then
               li.SubItems.Add('Yes')
            else
               li.SubItems.Add('No');
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='Protocol Supported';
      case WMI_ReadInteger(1, machine,'root\cimv2', 'Win32_FloppyController','ProtocolSupported') of
         1:  li.SubItems.Add('Other');
         2:  li.SubItems.Add('Unknown');
         3:  li.SubItems.Add('EISA');
         4:  li.SubItems.Add('ISA');
         5:  li.SubItems.Add('PCI');
         6:  li.SubItems.Add('ATA or ATAPI');
         7:  li.SubItems.Add('Flexible Diskette');
         8:  li.SubItems.Add('1496');
         9:  li.SubItems.Add('SCSI Parallel Interface');
         10: li.SubItems.Add('SCSI Fibre Channel Protocol');
         11: li.SubItems.Add('SCSI Serial Bus Protocol');
         12: li.SubItems.Add('SCSI Serial Bus Protocol-2 (1394)');
         13: li.SubItems.Add('SCSI Serial Storage Architecture');
         14: li.SubItems.Add('VESA');
         15: li.SubItems.Add('PCMCIA');
         16: li.SubItems.Add('Universal Serial Bus');
         17: li.SubItems.Add('Parallel Protocol');
         18: li.SubItems.Add('ESCON');
         19: li.SubItems.Add('Diagnostic');
         20: li.SubItems.Add('I2C');
         21: li.SubItems.Add('Power');
         22: li.SubItems.Add('HIPPI');
         23: li.SubItems.Add('MultiBus');
         24: li.SubItems.Add('VME');
         25: li.SubItems.Add('IPI');
         26: li.SubItems.Add('IEEE-488');
         27: li.SubItems.Add('RS232');
         28: li.SubItems.Add('IEEE 802.3 10BASE5');
         29: li.SubItems.Add('IEEE 802.3 10BASE2');
         30: li.SubItems.Add('IEEE 802.3 1BASE5');
         31: li.SubItems.Add('IEEE 802.3 10BROAD36');
         32: li.SubItems.Add('IEEE 802.3 100BASEVG');
         33: li.SubItems.Add('IEEE 802.5 Token-Ring');
         34: li.SubItems.Add('ANSI X3T9.5 FDDI');
         35: li.SubItems.Add('MCA');
         36: li.SubItems.Add('ESDI');
         37: li.SubItems.Add('IDE');
         38: li.SubItems.Add('CMD');
         39: li.SubItems.Add('ST506');
         40: li.SubItems.Add('DSSI');
         41: li.SubItems.Add('QIC2');
         42: li.SubItems.Add('Enhanced ATA/IDE');
         43: li.SubItems.Add('AGP');
         44: li.SubItems.Add('TWIRP (two-way infrared)');
         45: li.SubItems.Add('FIR (fast infrared)');
         46: li.SubItems.Add('FIR (fast infrared)');
         47: li.SubItems.Add('IrBus');
      end;
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='Status';
            li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyController','Status'));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='StatusInfo';
            li.SubItems.Add(wmiStatusInfo(WMI_ReadInteger(i, machine,'root\cimv2', 'Win32_FloppyController','StatusInfo')));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='SystemName';
            li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyController','SystemName'));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='TimeOfLastReset';
            li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyController','TimeOfLastReset'));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='CreationClassName';
            li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyController','CreationClassName'));
            pb.Position:=pb.Position+1;

            li:=lv.Items.Add;
            li.ImageIndex:=1;
            li.Caption:='SystemCreationClassName';
            li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_FloppyController','SystemCreationClassName'));
            pb.Position:=pb.Position+1;

         end;
      end;
   end
   //---------------------------------------------------------------------------
   else if item='Hardware\Devices\ROM' then
   begin
      pb.max:=50;
      CoInitialize(nil);
      lv.Clear;
      lv.Columns.Items[0].Width:=200;
      lv.Columns.Items[1].Width:=400;
      lv.Columns.Items[2].Width:=0;

      // http://msdn.microsoft.com/en-us/library/aa394081(VS.85).aspx
      // not finished
      countItems:=WMI_CountValues(machine,'root\cimv2', 'Win32_CDROMDrive','CreationClassName');
      if countItems=0 then
         countItems:=1;
      for i:=1 to countItems do
      begin
         li:=lv.Items.Add;
         li.ImageIndex:=-1;
         li.Caption:='';
         li.SubItems.Add('ROM #'+IntToStr(i)+' of '+IntToStr(countItems));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Availability';
         li.SubItems.Add(wmiAvailability(WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_CDROMDrive','Availability')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Capabilities';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','Capabilities'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='CapabilityDescriptions';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','CapabilityDescriptions'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Caption';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','Caption'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='CompressionMethod';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','CompressionMethod'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ConfigManagerErrorCode';
         li.SubItems.Add(wmiConfigManagerErrorCode(WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_CDROMDrive','ConfigManagerErrorCode')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ConfigManagerUserConfig';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','ConfigManagerUserConfig'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='CreationClassName';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','CreationClassName'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='DefaultBlockSize';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','DefaultBlockSize'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Description';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','Description'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='DeviceID';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','DeviceID'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Drive';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','Drive'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='DriveIntegrity';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','DriveIntegrity'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ErrorCleared';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','ErrorCleared'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ErrorDescription';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','ErrorDescription'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ErrorMethodology';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','ErrorMethodology'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='FileSystemFlags';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','FileSystemFlags'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='FileSystemFlagsEx';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','FileSystemFlagsEx'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Id';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','Id'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='InstallDate';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','InstallDate'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='LastErrorCode';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','LastErrorCode'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Manufacturer';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','Manufacturer'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='MaxBlockSize';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','MaxBlockSize'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='MaximumComponentLength';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','MaximumComponentLength'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='MaxMediaSize';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','MaxMediaSize'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Media Loaded';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','MediaLoaded'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Media Type';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','MediaType'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='MfrAssignedRevisionLevel';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','MfrAssignedRevisionLevel'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='MinBlockSize';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','MinBlockSize'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Name';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','Name'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='NeedsCleaning';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','NeedsCleaning'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='NumberOfMediaSupported';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','NumberOfMediaSupported'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='PNPDeviceID';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','PNPDeviceID'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='PowerManagement Capabilities';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','PowerManagementCapabilities'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Power Management Supported';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','PowerManagementSupported'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Revision Level';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','RevisionLevel'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SCSI Bus';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','SCSIBus'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SCSI Logical Unit';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','SCSILogicalUnit'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SCSI Port';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','SCSIPort'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SCSI Target Id';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','SCSITargetId'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Serial Number';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','SerialNumber'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Size';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','Size'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Status';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','Status'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Status Info';
         li.SubItems.Add(wmiStatusInfo(WMI_ReadInteger(i, machine,'root\cimv2', 'Win32_CDROMDrive','StatusInfo')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='System Name';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','SystemName'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Transfer Rate';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','TransferRate'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Volume Name';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','VolumeName'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Volume Serial Number';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','VolumeSerialNumber'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='System Creation Class Name';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_CDROMDrive','SystemCreationClassName'));
         pb.Position:=pb.Position+1;

      end;
   end
   //---------------------------------------------------------------------------
   else if item='Hardware\Devices\HDD' then
   begin
      CoInitialize(nil);
      lv.Clear;
      lv.Columns.Items[0].Width:=200;
      lv.Columns.Items[1].Width:=400;
      lv.Columns.Items[2].Width:=0;

      // http://msdn.microsoft.com/en-us/library/aa394132(VS.85).aspx
      // not finished
      countItems:=WMI_CountValues(machine,'root\cimv2', 'Win32_DiskDrive','CreationClassName');
      if countItems=0 then
      begin
         countItems:=1;
         pb.max:=52;
      end;
      for i:=1 to countItems do
      begin
         pb.max:=52*countItems;
         li:=lv.Items.Add;
         li.ImageIndex:=-1;
         li.Caption:='';
         li.SubItems.Add('HDD #'+IntToStr(i)+' of '+IntToStr(countItems));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Availability';
         li.SubItems.Add(wmiAvailability(WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_DiskDrive','Availability')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Bytes Per Sector';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','BytesPerSector'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Capabilities';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','Capabilities'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='CapabilityDescriptions';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','CapabilityDescriptions'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Caption';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','Caption'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='CompressionMethod';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','CompressionMethod'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ConfigManagerErrorCode';
         li.SubItems.Add(wmiConfigManagerErrorCode(WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_DiskDrive','ConfigManagerErrorCode')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ConfigManagerUserConfig';
         if WMI_ReadBoolean(i, machine,'root\cimv2', 'Win32_DiskDrive','ConfigManagerUserConfig') then
            li.SubItems.Add('Yes')
         else
            li.SubItems.Add('No');
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='CreationClassName';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','CreationClassName'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='DefaultBlockSize';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','DefaultBlockSize'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Description';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','Description'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Device ID';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','DeviceID'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ErrorCleared';
         if WMI_ReadBoolean(i, machine,'root\cimv2', 'Win32_DiskDrive','ErrorCleared') then
            li.SubItems.Add('Yes')
         else
            li.SubItems.Add('No');
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ErrorDescription';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','ErrorDescription'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ErrorMethodology';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','ErrorMethodology'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='FirmwareRevision';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','FirmwareRevision'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Index';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','Index'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='InstallDate';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','InstallDate'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='InterfaceType';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','InterfaceType'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='LastErrorCode';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','LastErrorCode'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Manufacturer';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','Manufacturer'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='MaxBlockSize';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','MaxBlockSize'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='MaxMediaSize';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','MaxMediaSize'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='MediaLoaded';
         if WMI_ReadBoolean(i, machine,'root\cimv2', 'Win32_DiskDrive','MediaLoaded') then
            li.SubItems.Add('Yes')
         else
            li.SubItems.Add('No');
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='MediaType';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','MediaType'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='MinBlockSize';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','MinBlockSize'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Model';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','Model'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Name';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','Name'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='NeedsCleaning';
         if WMI_ReadBoolean(i, machine,'root\cimv2', 'Win32_DiskDrive','NeedsCleaning') then
            li.SubItems.Add('Yes')
         else
            li.SubItems.Add('No');
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='NumberOfMediaSupported';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','NumberOfMediaSupported'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Partitions';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','Partitions'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='PNPDeviceID';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','PNPDeviceID'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='PowerManagementCapabilities';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','PowerManagementCapabilities'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='PowerManagementSupported';
         if WMI_ReadBoolean(i, machine,'root\cimv2', 'Win32_DiskDrive','PowerManagementSupported') then
            li.SubItems.Add('Yes')
         else
            li.SubItems.Add('No');
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SCSIBus';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','SCSIBus'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SCSILogicalUnit';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','SCSILogicalUnit'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SCSIPort';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','SCSIPort'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SCSITargetId';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','SCSITargetId'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SectorsPerTrack';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','SectorsPerTrack'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SerialNumber';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','SerialNumber'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Signature';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','Signature'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Size';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','Size'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Status';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','Status'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='StatusInfo';
         li.SubItems.Add(wmiStatusInfo(WMI_ReadInteger(i, machine,'root\cimv2', 'Win32_DiskDrive','StatusInfo')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SystemName';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','SystemName'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='TotalCylinders';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','TotalCylinders'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='TotalHeads';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','TotalHeads'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='TotalSectors';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','TotalSectors'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='TotalTracks';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','TotalTracks'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='TracksPerCylinder';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','TracksPerCylinder'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SystemCreationClassName';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_DiskDrive','SystemCreationClassName'));
         pb.Position:=pb.Position+1;

      end;
   end
   //---------------------------------------------------------------------------
   else if item='Hardware\Devices\USB\Controller' then
   begin
      CoInitialize(nil);
      lv.Clear;
      lv.Columns.Items[0].Width:=200;
      lv.Columns.Items[1].Width:=400;
      lv.Columns.Items[2].Width:=0;

      // http://msdn.microsoft.com/en-us/library/aa394132(VS.85).aspx
      // not finished
      countItems:=WMI_CountValues(machine,'root\cimv2', 'Win32_USBController','CreationClassName');
      if countItems=0 then
         countItems:=1;
      for i:=1 to countItems do
      begin
         li:=lv.Items.Add;
         li.ImageIndex:=-1;
         li.Caption:='';
         li.SubItems.Add('USB #'+IntToStr(i)+' of '+IntToStr(countItems));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Availability';
         li.SubItems.Add(wmiAvailability(WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_USBController','Availability')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Caption';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','Caption'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ConfigManagerErrorCode';
         li.SubItems.Add(wmiConfigManagerErrorCode(WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_USBController','ConfigManagerErrorCode')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ConfigManagerUserConfig';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','ConfigManagerUserConfig'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Description';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','Description'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='DeviceID';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','DeviceID'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ErrorCleared';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','ErrorCleared'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ErrorDescription';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','ErrorDescription'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='InstallDate';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','InstallDate'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='LastErrorCode';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','LastErrorCode'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Manufacturer';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','Manufacturer'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='MaxNumberControlled';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','MaxNumberControlled'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Name';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','Name'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='PNPDeviceID';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','PNPDeviceID'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='PowerManagementCapabilities';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','PowerManagementCapabilities'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='PowerManagementSupported';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','PowerManagementSupported'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ProtocolSupported';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','ProtocolSupported'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Status';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','Status'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='StatusInfo';
         li.SubItems.Add(wmiStatusInfo(WMI_ReadInteger(i, machine,'root\cimv2', 'Win32_USBController','StatusInfo')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SystemName';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','SystemName'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='TimeOfLastReset';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','TimeOfLastReset'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='CreationClassName';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','CreationClassName'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SystemCreationClassName';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBController','SystemCreationClassName'));
         pb.Position:=pb.Position+1;

      end;
   end
   //---------------------------------------------------------------------------
   else if item='Hardware\Devices\USB\HUB' then
   begin
      CoInitialize(nil);
      lv.Clear;
      lv.Columns.Items[0].Width:=200;
      lv.Columns.Items[1].Width:=400;
      lv.Columns.Items[2].Width:=0;

      // http://msdn.microsoft.com/en-us/library/aa394506(VS.85).aspx
      // not finished
      countItems:=WMI_CountValues(machine,'root\cimv2', 'Win32_USBHub','CreationClassName');
      if countItems=0 then
         countItems:=1;
      for i:=1 to countItems do
      begin
         li:=lv.Items.Add;
         li.ImageIndex:=-1;
         li.Caption:='';
         li.SubItems.Add('USB #'+IntToStr(i)+' of '+IntToStr(countItems));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Availability';
         li.SubItems.Add(wmiAvailability(WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_USBHub','Availability')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Caption';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','Caption'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ClassCode';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','ClassCode'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ConfigManagerErrorCode';
         li.SubItems.Add(wmiConfigManagerErrorCode(WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_USBHub','ConfigManagerErrorCode')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ConfigManagerUserCode';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','ConfigManagerUserCode'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='CurrentAlternativeSettings';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','CurrentAlternativeSettings'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='CurrentConfigValue';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','CurrentConfigValue'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Description';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','Description'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='DeviceID';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','DeviceID'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ErrorCleared';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','ErrorCleared'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ErrorDescription';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','ErrorDescription'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='GangSwitched';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','GangSwitched'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='InstallDate';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','InstallDate'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='LastErrorCode';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','LastErrorCode'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Name';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','Name'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='NumberOfConfigs';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','NumberOfConfigs'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='NumberOfPorts';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','NumberOfPorts'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='PNPDeviceID';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','PNPDeviceID'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='PowerManagementCapabilities';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','PowerManagementCapabilities'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='PowerManagementSupported';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','PowerManagementSupported'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ProtocolCode';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','ProtocolCode'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Status';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','Status'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='StatusInfo';
         li.SubItems.Add(wmiStatusInfo(WMI_ReadInteger(i, machine,'root\cimv2', 'Win32_USBHub','StatusInfo')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SubclassCode';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','SubclassCode'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SystemName';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','SystemName'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='USBVersion';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','USBVersion'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='CreationClassName';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','CreationClassName'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='SystemCreationClassName';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_USBHub','SystemCreationClassName'));
         pb.Position:=pb.Position+1;

      end;
   end
   //---------------------------------------------------------------------------
   else if item='Hardware\Memory' then
   begin
      lv.Clear;
      lv.Columns.Items[0].Width:=125;
      lv.Columns.Items[1].Width:=75;
      lv.Columns.Items[2].Width:=0;
      ms.dwLength:=SizeOf(TMemoryStatus);
      GlobalMemoryStatus(ms);

      // http://msdn.microsoft.com/en-us/library/aa366586(VS.85).aspx
      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Memory in use';
      li.SubItems.Add(IntToStr(ms.dwMemoryLoad)+'%');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Total Physical';
      li.SubItems.Add(FormatByteSize(ms.dwTotalPhys));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Avaible Physical';
      li.SubItems.Add(FormatByteSize(ms.dwAvailPhys));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Total PageFile';
      li.SubItems.Add(IntToStr(ms.dwTotalPageFile));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Avaible PageFile';
      li.SubItems.Add(IntToStr(ms.dwAvailPageFile));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Total Virtual';
      li.SubItems.Add(FormatByteSize(ms.dwTotalVirtual));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=-1;
      li.Caption:='Avaible Virtual';
      li.SubItems.Add(FormatByteSize(ms.dwAvailVirtual));
      pb.Position:=pb.Position+1;

   end
   //---------------------------------------------------------------------------
   else if item='Hardware\Monitor' then
   begin
      lv.Clear;
      lv.Columns.Items[0].Width:=130;
      lv.Columns.Items[1].Width:=75;
      lv.Columns.Items[2].Width:=0;

      li:=lv.Items.Add;
      li.ImageIndex:=2;
      li.Caption:='Vertical Refresh';
      li.SubItems.Add(IntToStr(GetMonVRefresh));
      pb.Position:=pb.Position+1;


      if OS.Version.ID<osVerWinVista then
      begin
         li:=lv.Items.Add;
         li.ImageIndex:=-1;
         li.Caption:='';
         CoInitialize(nil);

         // http://msdn.microsoft.com/en-us/library/aa394137(VS.85).aspx
         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Bits Per Pel';
         li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_DisplayConfiguration','BitsPerPel'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Caption';
         li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_DisplayConfiguration','Caption'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Description';
         li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_DisplayConfiguration','Description'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Device Name';
         li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_DisplayConfiguration','DeviceName'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Display Flags';
         li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_DisplayConfiguration','DisplayFlags'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Display Frequency';
         li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_DisplayConfiguration','DisplayFrequency'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Dither Type';
         li.SubItems.Add(wmiDitherType(WMI_ReadInteger(1, machine,'root\cimv2', 'Win32_DisplayConfiguration','DitherType')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Driver Version';
         li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_DisplayConfiguration','DriverVersion'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ICM Intent';
         case WMI_ReadInteger(1, machine,'root\cimv2', 'Win32_DisplayConfiguration','ICMIntent') of
            1: li.SubItems.Add('Saturation');
            2: li.SubItems.Add('Contrast');
            3: li.SubItems.Add('Exact Color');
         end;
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='ICM Method';
         case WMI_ReadInteger(1, machine,'root\cimv2', 'Win32_DisplayConfiguration','ICMMethod') of
            1: li.SubItems.Add('Disabled');
            2: li.SubItems.Add('Windows');
            3: li.SubItems.Add('Device Driver');
            4: li.SubItems.Add('Destination Device');
         end;
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Log Pixels';
         li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_DisplayConfiguration','LogPixels')+ ' px');
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Pels Height';
         li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_DisplayConfiguration','PelsHeight')+ ' px');
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Pels Width';
         li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_DisplayConfiguration','PelsWidth')+ ' px');
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Setting ID';
         li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_DisplayConfiguration','SettingID'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Specification Version';
         li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_DisplayConfiguration','SpecificationVersion'));
         pb.Position:=pb.Position+1;

      end;
   end
   //---------------------------------------------------------------------------
   else if item='Hardware\Sound' then
   begin
      CoInitialize(nil);
      lv.Clear;
      lv.Columns.Items[0].Width:=200;
      lv.Columns.Items[1].Width:=400;
      lv.Columns.Items[2].Width:=0;

      // http://msdn.microsoft.com/en-us/library/aa394463%28VS.85%29.aspx
      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Caption';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_SoundDevice','Caption'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Description';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_SoundDevice','Description'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_SoundDevice','Name'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Manufacturer';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_SoundDevice','Manufacturer'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Product Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_SoundDevice','ProductName'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Availability';
      li.SubItems.Add(wmiAvailability(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_SoundDevice','Availability')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Config Manager Error Code';
      li.SubItems.Add(wmiConfigManagerErrorCode(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_SoundDevice','ConfigManagerErrorCode')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Config Manager User Config';
      if WMI_ReadBoolean(1, machine,'root\cimv2', 'Win32_SoundDevice','ConfigManagerUserConfig') then
         li.SubItems.Add('Yes')
      else
         li.SubItems.Add('No');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Device ID';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_SoundDevice','DeviceID'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='DMA Buffer Size';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_SoundDevice','DMABufferSize'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='ErrorCleared';
      if WMI_ReadBoolean(1, machine,'root\cimv2', 'Win32_SoundDevice','ErrorCleared') then
         li.SubItems.Add('Yes')
      else
         li.SubItems.Add('No');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Error Description';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_SoundDevice','ErrorDescription'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Install Date';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_SoundDevice','InstallDate'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Last Error Code';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_SoundDevice','LastErrorCode'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='MPU401 Address';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_SoundDevice','MPU401Address'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='PNP Device ID';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_SoundDevice','PNPDeviceID'));
      pb.Position:=pb.Position+1;

      // array???
      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Power Management Capabilities';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_SoundDevice','PowerManagementCapabilities'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Power Management Supported';
      if WMI_ReadBoolean(1, machine,'root\cimv2', 'Win32_SoundDevice','PowerManagementSupported') then
         li.SubItems.Add('Yes')
      else
         li.SubItems.Add('No');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Status';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_SoundDevice','Status'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Status Info';
      li.SubItems.Add(wmiStatusInfo(WMI_ReadInteger(1, machine,'root\cimv2', 'Win32_SoundDevice','StatusInfo')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='System Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_SoundDevice','SystemName'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Creation Class Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_SoundDevice','CreationClassName'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='System Creation Class Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_SoundDevice','SystemCreationClassName'));
      pb.Position:=pb.Position+1;

   end
   //---------------------------------------------------------------------------
   else if item='Hardware\Motherboard' then
   begin
      CoInitialize(nil);
      lv.Clear;
      lv.Columns.Items[0].Width:=200;
      lv.Columns.Items[1].Width:=400;
      lv.Columns.Items[2].Width:=0;

      // http://msdn.microsoft.com/en-us/library/aa394072(VS.85).aspx
      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Caption';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','Caption'));
      pb.Position:=pb.Position+1;

      // array???
      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Config Options';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','ConfigOptions'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Creation Class Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','CreationClassName'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Depth';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','Depth'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Description';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','Description'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Hosting Board';
      if WMI_ReadBoolean(1,machine, 'root\cimv2', 'Win32_BaseBoard','HostingBoard') then
         li.SubItems.Add('Yes')
      else
         li.SubItems.Add('No');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Hot Swappable';
      if WMI_ReadBoolean(1,machine, 'root\cimv2', 'Win32_BaseBoard','HotSwappable') then
         li.SubItems.Add('Yes')
      else
         li.SubItems.Add('No');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Install Date';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','InstallDate'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Manufacturer';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','Manufacturer'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Model';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','Model'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','Name'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='OtherIdentifyingInfo';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','OtherIdentifyingInfo'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Part Number';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','PartNumber'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='PoweredOn';
      if WMI_ReadBoolean(1,machine, 'root\cimv2', 'Win32_BaseBoard','PoweredOn') then
         li.SubItems.Add('Yes')
      else
         li.SubItems.Add('No');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Product';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','Product'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Removable';
      if WMI_ReadBoolean(1,machine, 'root\cimv2', 'Win32_BaseBoard','Removable') then
         li.SubItems.Add('Yes')
      else
         li.SubItems.Add('No');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Replaceable';
      if WMI_ReadBoolean(1,machine, 'root\cimv2', 'Win32_BaseBoard','Replaceable') then
         li.SubItems.Add('Yes')
      else
         li.SubItems.Add('No');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Requirements Description';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','RequirementsDescription'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Requires Daughter Board';
      if WMI_ReadBoolean(1,machine, 'root\cimv2', 'Win32_BaseBoard','RequiresDaughterBoard') then
         li.SubItems.Add('Yes')
      else
         li.SubItems.Add('No');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Serial Number';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','SerialNumber'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='SKU';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','SKU'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Slot Layout';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','SlotLayout'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Special Requirements';
      if WMI_ReadBoolean(1,machine, 'root\cimv2', 'Win32_BaseBoard','SpecialRequirements') then
         li.SubItems.Add('Yes')
      else
         li.SubItems.Add('No');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Status';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','Status'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Tag';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','Tag'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Version';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','Version'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Weight';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','Weight'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Width';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_BaseBoard','Width'));
      pb.Position:=pb.Position+1;

   end
   //---------------------------------------------------------------------------
   else if item='Hardware\Video Card\Controller' then
   begin
      if OS.Version.ID>=osVerWinVista then
      begin
      CoInitialize(nil);
      lv.Clear;
      lv.Columns.Items[0].Width:=200;
      lv.Columns.Items[1].Width:=400;
      lv.Columns.Items[2].Width:=0;

      // http://msdn.microsoft.com/en-us/library/aa394512%28VS.85%29.aspx

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Caption';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','Caption'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Description';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','Description'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','Name'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Video Architecture';
      case WMI_ReadInteger(1, machine,'root\cimv2', 'Win32_VideoController','VideoArchitecture') of
         1:   li.SubItems.Add('Other');
         2:   li.SubItems.Add('Unknown');
         3:   li.SubItems.Add('CGA');
         4:   li.SubItems.Add('EGA');
         5:   li.SubItems.Add('VGA');
         6:   li.SubItems.Add('SVGA');
         7:   li.SubItems.Add('MDA');
         8:   li.SubItems.Add('HCG');
         9:   li.SubItems.Add('MCGA');
         10:  li.SubItems.Add('8514A');
         11:  li.SubItems.Add('XGA');
         12:  li.SubItems.Add('Linear Frame Buffer');
         160: li.SubItems.Add('PC-98');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Video Memory Type';
      case WMI_ReadInteger(1, machine,'root\cimv2', 'Win32_VideoController','VideoMemoryType') of
         1:  li.SubItems.Add('Other');
         2:  li.SubItems.Add('Unknown');
         3:  li.SubItems.Add('VRAM');
         4:  li.SubItems.Add('DRAM');
         5:  li.SubItems.Add('SRAM');
         6:  li.SubItems.Add('WRAM');
         7:  li.SubItems.Add('EDO RAM');
         8:  li.SubItems.Add('Burst Synchronous DRAM');
         9:  li.SubItems.Add('Pipelined Burst SRAM');
         10: li.SubItems.Add('CDRAM');
         11: li.SubItems.Add('3DRAM');
         12: li.SubItems.Add('SDRAM');
         13: li.SubItems.Add('SGRAM');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Adapter DAC Type';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','AdapterDACType'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Adapter RAM';
      li.SubItems.Add(FormatByteSize(WMI_ReadInteger(1, machine,'root\cimv2', 'Win32_VideoController','AdapterRAM')));
      pb.Position:=pb.Position+1;

      // array???
      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Accelerator Capabilities';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','AcceleratorCapabilities'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Adapter Compatibility';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','AdapterCompatibility'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Availability';
      li.SubItems.Add(wmiAvailability(WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_VideoController','Availability')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Capability Descriptions';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','CapabilityDescriptions'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Color Table Entries';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','ColorTableEntries'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Config Manager Error Code';
      li.SubItems.Add(wmiConfigManagerErrorCode(WMI_ReadInteger(1,machine, 'root\cimv2', 'Win32_VideoController','ConfigManagerErrorCode')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Config Manager User Config';
      if WMI_ReadBoolean(1, machine,'root\cimv2', 'Win32_VideoController','ConfigManagerUserConfig') then
         li.SubItems.Add('Yes')
      else
         li.SubItems.Add('No');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Current Bits Per Pixel';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','CurrentBitsPerPixel')+' bits');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Current Horizontal Resolution';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','CurrentHorizontalResolution')+' px');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Current Number Of Colors';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','CurrentNumberOfColors'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Current Number Of Columns';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','CurrentNumberOfColumns'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Current Number Of Rows';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','CurrentNumberOfRows'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Current Refresh Rate';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','CurrentRefreshRate')+' Hz');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Current Scan Mode';
      case WMI_ReadInteger(1, machine,'root\cimv2', 'Win32_VideoController','CurrentScanMode') of
         1: li.SubItems.Add('Other');
         2: li.SubItems.Add('Unknown');
         3: li.SubItems.Add('Interlaced');
         4: li.SubItems.Add('Non-Interlaced');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Current Vertical Resolution';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','CurrentVerticalResolution')+' px');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Device ID';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','DeviceID'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Device Specific Pens';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','DeviceSpecificPens'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Dither Type';
      li.SubItems.Add(wmiDitherType(WMI_ReadInteger(1, machine,'root\cimv2', 'Win32_VideoController','DitherType')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Driver Date';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','DriverDate'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Driver Version';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','DriverVersion'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Error Cleared';
      if WMI_ReadBoolean(1, machine,'root\cimv2', 'Win32_VideoController','ErrorCleared') then
         li.SubItems.Add('Yes')
      else
         li.SubItems.Add('No');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Error Description';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','ErrorDescription'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='ICM Intent';
      case WMI_ReadInteger(1, machine,'root\cimv2', 'Win32_VideoController','ICMIntent') of
         1: li.SubItems.Add('Saturation');
         2: li.SubItems.Add('Contrast');
         3: li.SubItems.Add('Exact Color');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='ICM Method';
      case WMI_ReadInteger(1, machine,'root\cimv2', 'Win32_VideoController','ICMMethod') of
         1: li.SubItems.Add('Disabled');
         2: li.SubItems.Add('Windows');
         3: li.SubItems.Add('Device Driver');
         4: li.SubItems.Add('Destination Device');
      end;
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Inf Filename';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','InfFilename'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Inf Section';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','InfSection'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Install Date';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','InstallDate'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Installed Display Drivers';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','InstalledDisplayDrivers'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Last Error Code';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','LastErrorCode'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Max Memory Supported';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','MaxMemorySupported'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Max Number Controlled';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','MaxNumberControlled'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Max Refresh Rate';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','MaxRefreshRate')+' Hz');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Min Refresh Rate';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','MinRefreshRate')+' Hz');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Monochrome';
      if WMI_ReadBoolean(1, machine,'root\cimv2', 'Win32_VideoController','Monochrome') then
         li.SubItems.Add('Yes')
      else
         li.SubItems.Add('No');
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Number Of Color Planes';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','NumberOfColorPlanes'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Number Of Video Pages';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','NumberOfVideoPages'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='PNP Device ID';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','PNPDeviceID'));
      pb.Position:=pb.Position+1;

      // array???
      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Power Management Capabilities';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','PowerManagementCapabilities'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Power Management Supported';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','PowerManagementSupported'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Protocol Supported';
      li.SubItems.Add(wmiProtocolSupported(WMI_ReadInteger(1, machine,'root\cimv2', 'Win32_VideoController','ProtocolSupported')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Reserved System Palette Entries';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','ReservedSystemPaletteEntries'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Specification Version';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','SpecificationVersion'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Status';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','Status'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Status Info';
      li.SubItems.Add(wmiStatusInfo(WMI_ReadInteger(i, machine,'root\cimv2', 'Win32_VideoController','StatusInfo')));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='System Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','SystemName'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='System Palette Entries';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','SystemPaletteEntries'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Time Of Last Reset';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','TimeOfLastReset'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Video Mode';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','VideoMode'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Video Mode Description';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','VideoModeDescription'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Video Processor';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','VideoProcessor'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='Creation Class Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','CreationClassName'));
      pb.Position:=pb.Position+1;

      li:=lv.Items.Add;
      li.ImageIndex:=1;
      li.Caption:='System Creation Class Name';
      li.SubItems.Add(WMI_ReadData(1, machine,'root\cimv2', 'Win32_VideoController','SystemCreationClassName'));
      pb.Position:=pb.Position+1;

      end;
   end
   //---------------------------------------------------------------------------
   else if item='Network\Network Adapter' then
   begin
      CoInitialize(nil);
      lv.Clear;
      lv.Columns.Items[0].Width:=200;
      lv.Columns.Items[1].Width:=400;
      lv.Columns.Items[2].Width:=0;

      // http://msdn.microsoft.com/en-us/library/aa394216(VS.85).aspx
      countItems:=WMI_CountValues(machine,'root\cimv2', 'Win32_NetworkAdapter','Caption');
      pb.max:=countItems*40;
      for i:=1 to countItems do
      begin
         li:=lv.Items.Add;
         li.ImageIndex:=-1;
         li.Caption:='';
         li.SubItems.Add('Adapter #'+IntToStr(i));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Adapter Type';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','AdapterType'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Adapter Type ID';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','AdapterTypeID'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Auto Sense';
         if WMI_ReadBoolean(i,machine, 'root\cimv2', 'Win32_NetworkAdapter','AutoSense') then
            li.SubItems.Add('Yes')
         else
            li.SubItems.Add('No');
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Availability';
         li.SubItems.Add(wmiAvailability(WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_NetworkAdapter','Availability')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Caption';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','Caption'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Config Manager Error Code';
         li.SubItems.Add(wmiConfigManagerErrorCode(WMI_ReadInteger(i,machine, 'root\cimv2', 'Win32_NetworkAdapter','ConfigManagerErrorCode')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Config Manager User Config';
         if WMI_ReadBoolean(i,machine, 'root\cimv2', 'Win32_NetworkAdapter','ConfigManagerUserConfig') then
            li.SubItems.Add('Yes')
         else
            li.SubItems.Add('No');
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='CreationClassName';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','CreationClassName'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Description';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','Description'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Device ID';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','DeviceID'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Error Cleared';
         if WMI_ReadBoolean(i,machine, 'root\cimv2', 'Win32_NetworkAdapter','ErrorCleared') then
            li.SubItems.Add('Yes')
         else
            li.SubItems.Add('No');
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Error Description';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','ErrorDescription'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='GUID';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','GUID'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Index';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','Index'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Install Date';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','InstallDate'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Installed';
         if WMI_ReadBoolean(i,machine, 'root\cimv2', 'Win32_NetworkAdapter','Installed') then
            li.SubItems.Add('Yes')
         else
            li.SubItems.Add('No');
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Interface Index';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','InterfaceIndex'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Last Error Code';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','LastErrorCode'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='MAC Address';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','MACAddress'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Manufacturer';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','Manufacturer'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Max Number Controlled';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','MaxNumberControlled'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Max Speed';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','Max Speed'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Name';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','Name'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Net Connection ID';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','NetConnectionID'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Net Connection Status';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','NetConnectionStatus'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Net Enabled';
         if WMI_ReadBoolean(1,machine, 'root\cimv2', 'Win32_NetworkAdapter','NetEnabled') then
            li.SubItems.Add('Yes')
         else
            li.SubItems.Add('No');
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='NetworkAddresses';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','NetworkAddresses'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Permanent Address';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','PermanentAddress'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Physical Adapter';
         if WMI_ReadBoolean(i,machine, 'root\cimv2', 'Win32_NetworkAdapter','PhysicalAdapter') then
            li.SubItems.Add('Yes')
         else
            li.SubItems.Add('No');
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='PNP Device ID';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','PNPDeviceID'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Power Management Capabilities';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','PowerManagementCapabilities'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Power Management Supported';
         if WMI_ReadBoolean(i,machine, 'root\cimv2', 'Win32_NetworkAdapter','PowerManagementSupported') then
            li.SubItems.Add('Yes')
         else
            li.SubItems.Add('No');
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Product Name';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','ProductName'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Service Name';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','ServiceName'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Speed';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','Speed'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Status';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','Status'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='StatusInfo';
         li.SubItems.Add(wmiStatusInfo(WMI_ReadInteger(i, machine,'root\cimv2', 'Win32_NetworkAdapter','StatusInfo')));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='System Name';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','SystemName'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='Time Of Last Reset';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','TimeOfLastReset'));
         pb.Position:=pb.Position+1;

         li:=lv.Items.Add;
         li.ImageIndex:=1;
         li.Caption:='System Creation Class Name';
         li.SubItems.Add(WMI_ReadData(i, machine,'root\cimv2', 'Win32_NetworkAdapter','SystemCreationClassName'));
         pb.Position:=pb.Position+1;

      end;
   end;
end;

//-------------------------------------------------------------------------------------------------

end.
