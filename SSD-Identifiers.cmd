@echo off
rem SSD Identifiers - read-only. Saves a BEFORE file to Downloads, then compares it with the drives now.
rem Shows every SSD except the drive Windows is running from.
set "SSDTOOL_SELF=%~f0"
if defined SSDTOOL_TEST goto test
start "" powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -Command "iex ((Get-Content -LiteralPath $env:SSDTOOL_SELF -Raw) -split ('#P'+'S#'),2)[1]"
exit /b
:test
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -Command "iex ((Get-Content -LiteralPath $env:SSDTOOL_SELF -Raw) -split ('#P'+'S#'),2)[1]"
exit /b
#PS#
Add-Type -TypeDefinition @'
using System; using System.ComponentModel; using System.Runtime.InteropServices; using Microsoft.Win32.SafeHandles;
public static class NvmeQuery {
 [DllImport("kernel32.dll",SetLastError=true,CharSet=CharSet.Unicode)] static extern SafeFileHandle CreateFileW(string n,uint a,uint s,IntPtr p,uint d,uint f,IntPtr t);
 [DllImport("kernel32.dll",SetLastError=true)] static extern bool DeviceIoControl(SafeFileHandle h,uint c,byte[] i,int il,byte[] o,int ol,out int r,IntPtr v);
 // prop 49 = adapter (Identify Controller), 50 = device (Identify Namespace). The handle has no read or write access.
 public static byte[] Identify(int disk,int prop,int cns,int nsid){
  using(SafeFileHandle h=CreateFileW("\\\\.\\PhysicalDrive"+disk,0,3,IntPtr.Zero,3,0,IntPtr.Zero)){
   if(h.IsInvalid) throw new Win32Exception(Marshal.GetLastWin32Error());
   byte[] b=new byte[48+4096]; int[] q={prop,0,3,1,cns,nsid,40,4096};
   for(int k=0;k<q.Length;k++) BitConverter.GetBytes(q[k]).CopyTo(b,k*4);
   byte[] o=new byte[b.Length]; int r;
   if(!DeviceIoControl(h,0x2D1400,b,b.Length,o,o.Length,out r,IntPtr.Zero)) throw new Win32Exception(Marshal.GetLastWin32Error());
   int off=8+BitConverter.ToInt32(o,24), len=BitConverter.ToInt32(o,28);
   if(len<4096||off<8||off+4096>o.Length) throw new Exception("unexpected reply from driver");
   byte[] d=new byte[4096]; Array.Copy(o,off,d,0,4096); return d; } } }
'@

$DataMark = 'SNAPSHOT DATA (used by Compare - do not edit below this line)'
$Fields = [ordered]@{
    SN = 'Serial (SN)'; MN = 'Model (MN)'; FR = 'Firmware (FR)'; VID = 'PCI VID'; SSVID = 'SSVID'
    WinSerial = 'Serial in Windows'; NGUID = 'NGUID'; EUI64 = 'EUI-64'; SUBNQN = 'NQN (SUBNQN)'
}

function Format-Line($Name, $Value) {
    $v = "$Value"
    if ($v.Trim() -eq '') { $v = '(not reported)' }
    "  {0,-24}{1}" -f $Name, $v
}
function Get-Text($Bytes, $Offset, $Length) { [Text.Encoding]::ASCII.GetString($Bytes, $Offset, $Length).Trim([char]0, ' ') }
function Get-HexId($Bytes, $Offset, $Length) {
    $h = [BitConverter]::ToString($Bytes, $Offset, $Length).Replace('-', '')
    if ($h -match '^0+$') { 'blank (all zeros)' } else { $h }
}
function Get-DownloadsPath {
    $p = $null
    try { $p = (New-Object -ComObject Shell.Application).NameSpace('shell:Downloads').Self.Path } catch {}
    if (-not $p) { $p = Join-Path $env:USERPROFILE 'Downloads' }
    $p
}

# Reads every SSD except the Windows drive. Returns the text report and one record per drive.
function Get-Scan {
    $ErrorActionPreference = 'Stop'
    $boot = (Get-Partition -DriveLetter $env:SystemDrive[0]).DiskNumber
    if ($null -eq $boot) { throw 'Could not work out which drive Windows is running from.' }
    $phys = @(Get-PhysicalDisk)
    $wmi = @(Get-CimInstance Win32_DiskDrive)
    $vols = @(Get-CimInstance Win32_Volume)
    $drives = @()
    $text = @(
        "SSD IDENTIFIERS   $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
        foreach ($d in (Get-Disk | Where-Object { $_.Number -ne $boot } | Sort-Object Number)) {
            $p = $phys | Where-Object { $_.DeviceId -eq "$($d.Number)" } | Select-Object -First 1
            if ($p.MediaType -eq 'HDD') { continue }
            $w = $wmi | Where-Object { $_.Index -eq $d.Number } | Select-Object -First 1
            $parent = ''
            try { $parent = "$((Get-PnpDeviceProperty -InstanceId $w.PNPDeviceID -KeyName DEVPKEY_Device_Parent).Data)" } catch {}
            $rec = [ordered]@{
                Number = [int]$d.Number; Size = "$($d.Size)"; Slot = $parent; Adapter = "$($d.AdapterSerialNumber)".Trim()
                SN = "$($d.SerialNumber)".Trim(); MN = "$($d.Model)".Trim(); FR = "$($d.FirmwareVersion)".Trim()
                VID = ''; SSVID = ''; WinSerial = "$($d.SerialNumber)".Trim(); NGUID = ''; EUI64 = ''; SUBNQN = ''; Error = ''
            }
            ''
            '=' * 78
            "DISK $($d.Number)   $([Math]::Round($d.Size / 1e9)) GB   $($d.FriendlyName)"
            '=' * 78
            'WINDOWS'
            Format-Line 'Serial number' $d.SerialNumber
            Format-Line 'Adapter serial' $d.AdapterSerialNumber
            Format-Line 'Unique ID' $d.UniqueId
            Format-Line 'Model' $d.Model
            Format-Line 'Firmware' $d.FirmwareVersion
            Format-Line 'Type / bus' "$($p.MediaType) / $($d.BusType)"
            Format-Line 'Size (bytes)' $d.Size
            Format-Line 'Health' $d.HealthStatus
            Format-Line 'Partition style' $d.PartitionStyle
            Format-Line 'Disk GUID (GPT)' $d.Guid
            if ($d.PartitionStyle -eq 'MBR') { Format-Line 'Disk signature (MBR)' ('{0:X8}' -f $d.Signature) }
            Format-Line 'Location' $d.Location
            Format-Line 'Disk PNP ID' $w.PNPDeviceID
            Format-Line 'Controller / enclosure' $parent
            if ($d.BusType -eq 'NVMe') {
                ''
                'NVME CONTROLLER (read from the drive itself)'
                try {
                    $c = [NvmeQuery]::Identify($d.Number, 49, 1, 0)
                    $rec.SN = Get-Text $c 4 20; $rec.MN = Get-Text $c 24 40; $rec.FR = Get-Text $c 64 8
                    $rec.VID = '{0:X4}' -f [BitConverter]::ToUInt16($c, 0); $rec.SSVID = '{0:X4}' -f [BitConverter]::ToUInt16($c, 2)
                    $rec.SUBNQN = Get-Text $c 768 256
                    Format-Line 'Serial (SN)' $rec.SN
                    if ($rec.SN -and $d.AdapterSerialNumber -and -not $d.AdapterSerialNumber.Trim().StartsWith($rec.SN)) {
                        '  ** MISMATCH: Windows shows a different serial above. It may be out of date;'
                        '     shut down fully, start again, then compare.'
                    }
                    Format-Line 'Model (MN)' $rec.MN
                    Format-Line 'Firmware (FR)' $rec.FR
                    Format-Line 'PCI VID / SSVID' "$($rec.VID) / $($rec.SSVID)"
                    Format-Line 'IEEE OUI' ('{0:X2}{1:X2}{2:X2}' -f $c[75], $c[74], $c[73])
                    Format-Line 'Controller ID' ('0x{0:X4}' -f [BitConverter]::ToUInt16($c, 78))
                    Format-Line 'FRU GUID (FGUID)' (Get-HexId $c 112 16)
                    Format-Line 'NQN (SUBNQN)' $rec.SUBNQN
                } catch {
                    $rec.Error = $_.Exception.GetBaseException().Message
                    $rec.SN = ''
                    Format-Line 'Could not read' $rec.Error
                }
                try {
                    $n = [NvmeQuery]::Identify($d.Number, 50, 0, 1)
                    $rec.NGUID = Get-HexId $n 104 16; $rec.EUI64 = Get-HexId $n 120 8
                    Format-Line 'Namespace 1 NGUID' $rec.NGUID
                    Format-Line 'Namespace 1 EUI-64' $rec.EUI64
                } catch { Format-Line 'Namespace IDs' "could not read: $($_.Exception.GetBaseException().Message)" }
            }
            $drives += [pscustomobject]$rec
            ''
            'PARTITIONS'
            $parts = @(Get-Partition -DiskNumber $d.Number -ErrorAction SilentlyContinue)
            if (-not $parts) { '  (none)' }
            foreach ($q in $parts) {
                $l = if ([int]$q.DriveLetter) { "$($q.DriveLetter):" } else { 'no letter' }
                Format-Line "#$($q.PartitionNumber) $($q.Type)" "$l, $([Math]::Round($q.Size / 1e9, 2)) GB, GUID $($q.Guid)"
                $v = $vols | Where-Object { $q.AccessPaths -contains $_.DeviceID } | Select-Object -First 1
                if ($v -and $v.SerialNumber) { Format-Line '   Volume serial' ('{0:X4}-{1:X4}' -f ($v.SerialNumber -shr 16), ($v.SerialNumber -band 0xFFFF)) }
            }
        }
        ''
        if ($drives.Count -eq 0) { 'No other SSDs found. Connect one and click Refresh.' }
        "Hidden: disk $boot, the drive Windows is running from."
    )
    [pscustomobject]@{ Text = ($text -join "`r`n"); Drives = $drives }
}

# Saves the report plus one data line per drive, then reads the file back to prove it is usable.
function Save-Before($Scan, $Folder) {
    if (@($Scan.Drives).Count -eq 0) { throw 'There is nothing to save: no other SSDs were found.' }
    $bad = @($Scan.Drives | Where-Object { $_.Error })
    if ($bad.Count) { throw "Disk $($bad[0].Number) could not be read, so nothing was saved: $($bad[0].Error)" }
    $path = Join-Path $Folder "SSD-before-$(Get-Date -Format 'yyyyMMdd-HHmmss').txt"
    $data = @($Scan.Drives | ForEach-Object { $_ | ConvertTo-Json -Compress })
    [IO.File]::WriteAllText($path, ($Scan.Text + "`r`n`r`n" + $DataMark + "`r`n" + ($data -join "`r`n") + "`r`n"))
    if (@(Read-Before $path).Count -ne $data.Count) { throw "The file was written but could not be read back: $path" }
    $path
}
function Read-Before($Path) {
    $parts = [IO.File]::ReadAllText($Path) -split [regex]::Escape($DataMark), 2
    if ($parts.Count -lt 2) { throw 'This is not a BEFORE file from this tool. Use one made with "1. Save BEFORE".' }
    foreach ($line in ($parts[1] -split "`r?`n")) { if ($line.Trim()) { $line | ConvertFrom-Json } }
}
function Find-LatestBefore($Folder) {
    Get-ChildItem -LiteralPath $Folder -Filter 'SSD-before-*.txt' -File -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
}

# Pairs saved drives with current ones: same serial, then same slot and size, then the only drive of that size.
function Get-Comparison($Old, $New, $Name) {
    $old = @($Old); $new = @($New); $pairs = @{}; $used = @{}
    foreach ($pass in 1..3) {
        for ($i = 0; $i -lt $old.Count; $i++) {
            if ($pairs.ContainsKey($i)) { continue }
            $o = $old[$i]
            $hits = @(for ($j = 0; $j -lt $new.Count; $j++) {
                $n = $new[$j]
                if ($used.ContainsKey($j) -or $n.Size -ne $o.Size) { continue }
                if (($pass -eq 1 -and $o.SN -and $n.SN -ceq $o.SN) -or ($pass -eq 2 -and $o.Slot -and $n.Slot -eq $o.Slot) -or $pass -eq 3) { $j }
            })
            if ($hits.Count -ne 1) { continue }
            if ($pass -eq 3 -and @(0..($old.Count - 1) | Where-Object { -not $pairs.ContainsKey($_) -and $old[$_].Size -eq $o.Size }).Count -ne 1) { continue }
            $pairs[$i] = $hits[0]; $used[$hits[0]] = $true
        }
    }
    $changed = 0; $body = @()
    for ($i = 0; $i -lt $old.Count; $i++) {
        $o = $old[$i]; $gb = [Math]::Round([double]$o.Size / 1e9)
        $body += '', ('=' * 78)
        if (-not $pairs.ContainsKey($i)) {
            $body += "$gb GB DRIVE   (was disk $($o.Number))", ('=' * 78), "  NOT FOUND NOW: $($o.SN)", '  It is disconnected, or could not be matched safely by slot and size.'
            continue
        }
        $n = $new[$pairs[$i]]
        $body += "DISK $($n.Number)   $gb GB   $($n.MN)", ('=' * 78)
        if ($n.Error) { $body += "  COULD NOT READ THIS DRIVE: $($n.Error)"; continue }
        foreach ($k in $Fields.Keys) {
            $a = "$($o.$k)"; $b = "$($n.$k)"
            if ($a -ceq $b) {
                if ($a) { $body += "  {0,-20}same      {1}" -f $Fields[$k], $a }
            } else {
                if ($k -eq 'SN') { $changed++ }
                if (-not $a) { $a = '(blank)' }; if (-not $b) { $b = '(blank)' }
                $body += ("  {0,-20}CHANGED" -f $Fields[$k]), "      before  $a", "      now     $b"
            }
        }
        if ("$($o.SN)" -ceq "$($n.SN)") { $body += '  SERIAL NOT CHANGED. If you just flashed this drive, shut down fully,', '  disconnect power for a few seconds, start again and reopen this tool.' }
    }
    for ($j = 0; $j -lt $new.Count; $j++) {
        if (-not $used.ContainsKey($j)) { $body += '', ('=' * 78), "DISK $($new[$j].Number)   NOT IN THE SAVED FILE", ('=' * 78), "  Serial (SN)         $($new[$j].SN)" }
    }
    foreach ($g in ($new | Where-Object { $_.SN } | Group-Object SN | Where-Object { $_.Count -gt 1 })) { $body += '', "  ** DUPLICATE: $($g.Count) drives have the serial $($g.Name)" }
    @("COMPARE   $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')", "Saved file: $Name", '', "RESULT: $changed of $($old.Count) saved drive(s) now have a different serial.") + $body -join "`r`n"
}

# Checks that each SM2263XT drive has a complete, consistent profile. $LedgerRows is $null when there is no ledger.
function Get-ProfileCheck($Drives, $LedgerRows) {
    $out = @(); $good = 0; $total = 0
    foreach ($d in @($Drives)) {
        $gb = [Math]::Round([double]$d.Size / 1e9)
        $out += '', ('=' * 78), "DISK $($d.Number)   $gb GB   $($d.MN)", ('=' * 78)
        if ($d.Slot -notmatch 'VEN_(126F|1D97)&DEV_2263') { $out += '  Skipped: not an SM2263XT drive in an M.2 slot.'; continue }
        $total++
        if ($d.Error) { $out += "  FAIL  Could not read the drive: $($d.Error)"; continue }
        $id = [regex]::Match($d.Slot, 'VEN_([0-9A-F]{4})&DEV_([0-9A-F]{4})&SUBSYS_([0-9A-F]{4})([0-9A-F]{4})')
        $real = [double]$d.Size / 1e9
        $named = [regex]::Match($d.MN, '(\d+(?:\.\d+)?)\s*(GB|TB)')
        $label = if ($named.Success) { [double]::Parse($named.Groups[1].Value, [Globalization.CultureInfo]::InvariantCulture) * $(if ($named.Groups[2].Value -eq 'TB') { 1000 } else { 1 }) } else { 0 }
        $tests = @(
            @(($d.SN -match '^[0-9]{20}$'), "Serial is 20 digits ($($d.SN))", 'Set Length to 20 and enter Begin again.'),
            @((@($Drives | Where-Object { $_.SN -ceq $d.SN }).Count -eq 1), 'No other connected drive has this serial', 'Reflash one of them with the next serial.'),
            @((-not $d.Adapter -or $d.Adapter.StartsWith($d.SN)), 'Windows sees the same serial as the drive', 'Shut down fully, disconnect power for a few seconds and start again.'),
            @([bool]$d.MN, 'Model name is set', 'Tick Model in MP2 and enter a name.'),
            @(($label -gt 0 -and [Math]::Abs($label - $real) / $real -le 0.08), "Name matches the real size ($gb GB)", 'Put the real size in the model name, such as 512GB or 1TB.'),
            @([bool]$d.FR, "Firmware string is set ($($d.FR))", 'Tick FW Rev in MP2 and enter a value.'),
            @(($d.VID -eq '126F' -and $id.Groups[1].Value -eq '126F'), 'Vendor ID is 126F', 'Set PCI-VID and NVMe-VID to 126F.'),
            @(($d.SSVID -eq '126F' -and $id.Groups[4].Value -eq '126F'), 'Subsystem vendor ID is 126F', 'Set PCI-SVID and NVMe-SVID to 126F. Entering 2263 here is the usual mistake.'),
            @(($id.Groups[2].Value -eq '2263' -and $id.Groups[3].Value -eq '2263'), 'Device IDs are 2263', 'Set PCI-DID and PCI-SSID to 2263.')
        )
        if ($null -ne $LedgerRows) {
            $row = @($LedgerRows | Where-Object { $_.serial -eq $d.SN })
            $tests += , @(($row.Count -eq 1 -and $row[0].status -match '^(PENDING|LIVE)$'), 'Serial is in your ledger once, as PENDING or LIVE', 'Add it to the ledger or correct its status in Notepad.')
        }
        $bad = 0
        foreach ($t in $tests) { if ($t[0]) { $out += "  PASS  $($t[1])" } else { $bad++; $out += "  FAIL  $($t[1])", "        Fix: $($t[2])" } }
        if ($null -eq $LedgerRows) { $out += '  ----  Ledger not checked: none found in Documents\SSD Spoof' }
        if ($bad) { $out += '', "  PROFILE NOT READY: $bad problem(s) to fix" } else { $good++; $out += '', '  PROFILE OK' }
    }
    @("PROFILE CHECK   $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')", '', "RESULT: $good of $total SM2263XT drive(s) passed every check.") + $out -join "`r`n"
}
function Get-LedgerForCheck {
    $path = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'SSD Spoof\serial-ledger.csv'
    if (Test-Path -LiteralPath $path) { , @(Import-Csv -LiteralPath $path) } else { $null }
}

$Downloads = Get-DownloadsPath
if ($env:SSDTOOL_TEST) {
    if ($env:SSDTOOL_TEST -eq 'save') { Save-Before (Get-Scan) $env:SSDTOOL_FOLDER }
    elseif ($env:SSDTOOL_TEST -eq 'compare') { Get-Comparison @(Read-Before $env:SSDTOOL_FILE) (Get-Scan).Drives (Split-Path $env:SSDTOOL_FILE -Leaf) }
    elseif ($env:SSDTOOL_TEST -eq 'check') { Get-ProfileCheck (Get-Scan).Drives (Get-LedgerForCheck) }
    elseif ($env:SSDTOOL_TEST -ne 'functions') { (Get-Scan).Text }
    return
}

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
$black = [Drawing.Color]::FromArgb(10, 10, 14); $violet = [Drawing.Color]::FromArgb(170, 150, 255); $light = [Drawing.Color]::FromArgb(225, 225, 235)
$form = New-Object Windows.Forms.Form -Property @{ Text = 'SSD Identifiers'; Width = 1040; Height = 780; StartPosition = 'CenterScreen'; BackColor = $black; ForeColor = $light }
$box = New-Object Windows.Forms.RichTextBox -Property @{ ReadOnly = $true; WordWrap = $false; Dock = 'Fill'; BorderStyle = 'None'; BackColor = $black; ForeColor = $light; DetectUrls = $false; Font = (New-Object Drawing.Font 'Consolas', 10) }
$bar = New-Object Windows.Forms.FlowLayoutPanel -Property @{ Dock = 'Top'; AutoSize = $true; Padding = '8,8,8,8' }
$status = New-Object Windows.Forms.Label -Property @{ Dock = 'Bottom'; Height = 32; Padding = '10,7,0,0'; ForeColor = $violet }

function Show-Text($Text) {
    $box.Clear(); $box.Text = $Text
    foreach ($rule in @(@('(?m)^(DISK .*|\d+ GB DRIVE.*|WINDOWS|NVME CONTROLLER.*|PARTITIONS|COMPARE .*|SSD IDENTIFIERS .*|RESULT: .*)$', $violet),
                        @('(?m)^PROFILE CHECK .*$', $violet),
                        @('(?m)^  (FAIL  |PROFILE NOT READY).*$|^        Fix: .*$', [Drawing.Color]::FromArgb(255, 120, 120)),
                        @('(?m)^.*\bCHANGED$|^      now     .*$|^  PASS\b|^  PROFILE OK$', [Drawing.Color]::FromArgb(120, 230, 160)),
                        @('(?m)^      before  .*$', [Drawing.Color]::FromArgb(150, 150, 165)),
                        @('(?m)^  (SERIAL NOT CHANGED|disconnect power|NOT FOUND NOW|COULD NOT|\*\* ).*$', [Drawing.Color]::FromArgb(255, 190, 100)))) {
        foreach ($m in [regex]::Matches($box.Text, $rule[0])) { $box.Select($m.Index, $m.Length); $box.SelectionColor = $rule[1] }
    }
    $box.Select(0, 0)
}
function Invoke-Safely($Work) {
    $form.UseWaitCursor = $true; $bar.Enabled = $false; $status.Text = 'Reading drives...'
    [Windows.Forms.Application]::DoEvents()
    try { & $Work } catch { $status.Text = 'Something went wrong.'; [void][Windows.Forms.MessageBox]::Show($_.Exception.Message, 'SSD Identifiers') }
    finally { $form.UseWaitCursor = $false; $bar.Enabled = $true }
}
function Get-FreshScan { try { Update-HostStorageCache -ErrorAction Stop } catch {}; Get-Scan }
function Show-Comparison($Path) {
    Show-Text (Get-Comparison @(Read-Before $Path) (Get-FreshScan).Drives (Split-Path $Path -Leaf))
    $status.Text = "Compared with $Path"
}
function Add-Button($Label, $Width, $Work, $Main) {
    $b = New-Object Windows.Forms.Button -Property @{ Text = $Label; Width = $Width; Height = 34; FlatStyle = 'Flat'; ForeColor = $light; BackColor = [Drawing.Color]::FromArgb(30, 30, 42) }
    if ($Main) { $b.BackColor = [Drawing.Color]::FromArgb(84, 60, 200) }
    $b.Add_Click($Work); $bar.Controls.Add($b)
}
Add-Button '1. Save BEFORE' 150 { Invoke-Safely {
    $scan = Get-FreshScan; $path = Save-Before $scan $Downloads
    Show-Text $scan.Text; $status.Text = "Saved: $path   -   now flash, restart and open this tool again."
} } $true
Add-Button '2. Compare NOW' 150 { Invoke-Safely {
    $last = Find-LatestBefore $Downloads
    if (-not $last) { throw 'No BEFORE file in Downloads yet. Click "1. Save BEFORE" first.' }
    Show-Comparison $last.FullName
} } $true
Add-Button '3. Check profile' 150 { Invoke-Safely {
    Show-Text (Get-ProfileCheck (Get-FreshScan).Drives (Get-LedgerForCheck)); $status.Text = 'PROFILE OK means every value on the drive is set and consistent.'
} } $true
Add-Button 'Compare other file...' 160 {
    $dlg = New-Object Windows.Forms.OpenFileDialog -Property @{ Filter = 'BEFORE file|*.txt'; InitialDirectory = $Downloads }
    if ($dlg.ShowDialog($form) -eq 'OK') { $global:picked = $dlg.FileName; Invoke-Safely { Show-Comparison $global:picked } }
}
Add-Button 'Show drives' 110 { Invoke-Safely { Show-Text (Get-FreshScan).Text; $status.Text = 'Showing the drives as they are now.' } }
Add-Button 'Save this view' 120 { Invoke-Safely {
    $path = Join-Path $Downloads "SSD-report-$(Get-Date -Format 'yyyyMMdd-HHmmss').txt"
    [IO.File]::WriteAllText($path, ($box.Text -replace "`r?`n", "`r`n")); $status.Text = "Saved: $path"
} }
Add-Button 'Copy' 70 { if ($box.Text) { [Windows.Forms.Clipboard]::SetText($box.Text) } }
$form.Controls.Add($box); $form.Controls.Add($bar); $form.Controls.Add($status)
$form.Add_Shown({ Invoke-Safely {
    $last = Find-LatestBefore $Downloads
    if ($last) { Show-Comparison $last.FullName }
    else { Show-Text (Get-FreshScan).Text; $status.Text = 'Step 1: click "1. Save BEFORE", then flash your drive.' }
} })
[void]$form.ShowDialog()
