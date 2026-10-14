# OSI: User's Guide

> This is the Delphi version (2009-2010), **on hold**. The [VB.NET version](https://github.com/RemusRigo/OSI-VB.NET)
> is the one in development.



## Downloads & Runtimes

Download the latest release from the [Releases page](https://github.com/RemusRigo/OSI-Delphi/releases).

|Folder|Architecture|Required Runtime|
|-|-|-|
|`Win32`|32-bit|none (native Windows app)|



## Install

OSI is portable: there is no installer.

1. Copy `OSI.exe` and `Scanner.mod` to the same folder, for example `D:\My Apps\OSI\`.
2. Double-click `OSI.exe`.

> If Windows blocks the file ("Windows protected your PC"), right-click `OSI.exe` →
> **Properties** → check **Unblock** → **OK**, then try again.



## Usage

Choose a category on the left; its information is shown on the right as **Item** / **Value** pairs.
The information is read with WMI in the background, so the window stays responsive.

|Category|WMI class|
|-|-|
|Operating System|`Win32_OperatingSystem`|
|Boot Configuration|`Win32_BootConfiguration`|
|BIOS|`Win32_BIOS`|
|BaseBoard|`Win32_BaseBoard`|
|Processor|`Win32_Processor`|
|Disk Drives|`Win32_DiskDrive`|
|CD-ROM Drives|`Win32_CDROMDrive`|
|Floppy|`Win32_FloppyDrive`, `Win32_FloppyController`|
|Video|`Win32_VideoController`, `Win32_DisplayConfiguration`|
|Sound|`Win32_SoundDevice`|
|Network Adapters|`Win32_NetworkAdapter`|
|USB|`Win32_USBController`, `Win32_USBHub`|



## Uninstall

Delete the folder you copied the files to. OSI doesn't write any settings.
