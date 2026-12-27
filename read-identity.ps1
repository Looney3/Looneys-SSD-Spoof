# Shows the identity each NVMe drive reports. Read-only: it never writes to a drive.
# Usage: powershell -ExecutionPolicy Bypass -File .\read-identity.ps1
$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @'
using System; using System.ComponentModel; using System.Runtime.InteropServices; using Microsoft.Win32.SafeHandles;
public static class NvmeIdentity {
 [DllImport("kernel32.dll",SetLastError=true,CharSet=CharSet.Unicode)] static extern SafeFileHandle CreateFileW(string n,uint a,uint s,IntPtr p,uint d,uint f,IntPtr t);
 [DllImport("kernel32.dll",SetLastError=true)] static extern bool DeviceIoControl(SafeFileHandle h,uint c,byte[] i,int il,byte[] o,int ol,out int r,IntPtr v);
 // Asks the Windows NVMe driver for Identify Controller (CNS 01h). The handle has no read or write access.
 public static byte[] Read(int disk){
  using(SafeFileHandle h=CreateFileW("\\\\.\\PhysicalDrive"+disk,0,3,IntPtr.Zero,3,0,IntPtr.Zero)){
   if(h.IsInvalid) throw new Win32Exception(Marshal.GetLastWin32Error());
   byte[] b=new byte[48+4096]; int[] q={49,0,3,1,1,0,40,4096};
   for(int k=0;k<q.Length;k++) BitConverter.GetBytes(q[k]).CopyTo(b,k*4);
   byte[] o=new byte[b.Length]; int r;
   if(!DeviceIoControl(h,0x2D1400,b,b.Length,o,o.Length,out r,IntPtr.Zero)) throw new Win32Exception(Marshal.GetLastWin32Error());
   int off=8+BitConverter.ToInt32(o,24), len=BitConverter.ToInt32(o,28);
   if(len<4096||off<8||off+4096>o.Length) throw new Exception("unexpected reply from driver");
   byte[] d=new byte[4096]; Array.Copy(o,off,d,0,4096); return d; } } }
'@

function Get-Text($Bytes, $Offset, $Length) {
    [Text.Encoding]::ASCII.GetString($Bytes, $Offset, $Length).Trim([char]0, ' ')
}

foreach ($disk in (Get-CimInstance Win32_DiskDrive | Sort-Object Index)) {
    ''
    "Disk $($disk.Index)  ($([Math]::Round($disk.Size / 1e9)) GB)"
    try { $c = [NvmeIdentity]::Read([int]$disk.Index) }
    catch { '  Skipped: no NVMe identity available (normal for USB and SATA drives)'; continue }
    "  Serial (SN)      $(Get-Text $c 4 20)"
    "  Model (MN)       $(Get-Text $c 24 40)"
    "  Firmware (FR)    $(Get-Text $c 64 8)"
    '  VID / SSVID      {0:X4} / {1:X4}' -f [BitConverter]::ToUInt16($c, 0), [BitConverter]::ToUInt16($c, 2)
    "  Windows shows    $("$($disk.SerialNumber)".Trim())"
}
