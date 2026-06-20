unit InfoThreadData;

interface

function wmiAvailability(i : Integer) : String;
function wmiConfigManagerErrorCode(i : Integer) : String;
function wmiDitherType(i : Integer) : String;
function wmiProtocolSupported(i : Integer) : String;
function wmiStatusInfo(i : Integer) : String;

implementation

function wmiAvailability(i : Integer) : String;
var
   s : String;
begin
   case i of
         1:  s:='Other';
         2:  s:='Unknown';
         3:  s:='Running or Full Power';
         4:  s:='Warning';
         5:  s:='In Test';
         6:  s:='Not Applicable';
         7:  s:='Power Off';
         8:  s:='Off Line';
         9:  s:='Off Duty';
         10: s:='Degraded';
         11: s:='Not Installed';
         12: s:='Install Error';
         13: s:='Power Save - Unknown';
         14: s:='Power Save - Low Power Mode';
         15: s:='Power Save - Standby';
         16: s:='Power Cycle';
         17: s:='Power Save - Warning';
         else
            s:='';
   end;
   Result:=s;
end;

function wmiConfigManagerErrorCode(i : Integer) : String;
var
   s : String;
begin
   case i of
         0:  s:='Device is working properly';
         1:  s:='Device is not configured correctly';
         2:  s:='Windows cannot load the driver for this device';
         3:  s:='Driver for this device might be corrupted or the system may be low on memory or other resources';
         4:  s:='Device is not working properly. One of its drivers or the registry might be corrupted';
         5:  s:='Driver for the device requires a resource that Windows cannot manage';
         6:  s:='Boot configuration for the device conflicts with other devices';
         7:  s:='Cannot filter';
         8:  s:='Driver loader for the device is missing';
         9:  s:='Device is not working properly. The controlling firmware is incorrectly reporting the resources for the device';
         10: s:='Device cannot start';
         11: s:='Device failed';
         12: s:='Device cannot find enough free resources to use';
         13: s:='Windows cannot verify the device''s resources';
         14: s:='Device cannot work properly until the computer is restarted';
         15: s:='Device is not working properly due to a possible re-enumeration problem';
         16: s:='Windows cannot identify all of the resources that the device uses';
         17: s:='Device is requesting an unknown resource type';
         18: s:='Device drivers must be reinstalled';
         19: s:='Failure using the VxD loader';
         20: s:='Registry might be corrupted';
         21: s:='System failure. If changing the device driver is ineffective, see the hardware documentation. Windows is removing the device';
         22: s:='Device is disabled';
         23: s:='System failure. If changing the device driver is ineffective, see the hardware documentation';
         24: s:='Device is not present, not working properly, or does not have all of its drivers installed';
         25: s:='Windows is still setting up the device';
         26: s:='Windows is still setting up the device';
         27: s:='Device does not have valid log configuration';
         28: s:='Device drivers are not installed';
         29: s:='Device is disabled. The device firmware did not provide the required resources';
         30: s:='Device is using an IRQ resource that another device is using';
         31: s:='Device is not working properly. Windows cannot load the required device drivers';
         else
            s:='';
   end;
   Result:=s;
end;

function wmiDitherType(i : Integer) : String;
var
   s : String;
begin
   case i of
         1: s:='Other';
         2: s:='Unknown';
         3: s:='Enabled';
         4: s:='Disabled';
         5: s:='Not Applicable';
         else
            s:='';
   end;
   Result:=s;
end;

function wmiProtocolSupported(i : Integer) : String;
var
   s : String;
begin
   case i of
         1:  s:='Other';
         2:  s:='Unknown';
         3:  s:='EISA';
         4:  s:='ISA';
         5:  s:='PCI';
         6:  s:='ATA or ATAPI';
         7:  s:='Flexible Diskette';
         8:  s:='1496';
         9:  s:='SCSI Parallel Interface';
         10: s:='SCSI Fibre Channel Protocol';
         11: s:='SCSI Serial Bus Protocol';
         12: s:='SCSI Serial Bus Protocol-2 (1394';
         13: s:='SCSI Serial Storage Architecture';
         14: s:='VESA';
         15: s:='PCMCIA';
         16: s:='Universal Serial Bus';
         17: s:='Parallel Protocol';
         18: s:='ESCON';
         19: s:='Diagnostic';
         20: s:='I2C';
         21: s:='Power';
         22: s:='HIPPI';
         23: s:='MultiBus';
         24: s:='VME';
         25: s:='IPI';
         26: s:='IEEE-488';
         27: s:='RS232';
         28: s:='IEEE 802.3 10BASE5';
         29: s:='IEEE 802.3 10BASE2';
         30: s:='IEEE 802.3 1BASE5';
         31: s:='IEEE 802.3 10BROAD36';
         32: s:='IEEE 802.3 100BASEVG';
         33: s:='IEEE 802.5 Token-Ring';
         34: s:='ANSI X3T9.5 FDDI';
         35: s:='MCA';
         36: s:='ESDI';
         37: s:='IDE';
         38: s:='CMD';
         39: s:='ST506';
         40: s:='DSSI';
         41: s:='QIC2';
         42: s:='Enhanced ATA/IDE';
         43: s:='AGP';
         44: s:='TWIRP (two-way infrared)';
         45: s:='FIR (fast infrared)';
         46: s:='FIR (fast infrared)';
         47: s:='IrBus';
         else
            s:='';
   end;
   Result:=s;
end;

function wmiStatusInfo(i : Integer) : String;
var
   s : String;
begin
   case i of
         1: s:='Other';
         2: s:='Unknown';
         3: s:='Enabled';
         4: s:='Disabled';
         5: s:='Not Applicable';
         else
            s:='';
   end;
   Result:=s;
end;

end.
