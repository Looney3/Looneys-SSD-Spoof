# SM2263XT SSD Identity Reflash Guide

How to change the model name, serial number, firmware string and controller
IDs on an NVMe SSD that uses the Silicon Motion SM2263XT controller, and what
is actually happening when you do.

> **⚠️ Flashing erases the drive.** Back up anything you want to keep, and
> read the safety rules before you open the tool.

**Understand it:** [The short version](#the-short-version) ·
[What changes](#what-changes-and-what-doesnt) ·
[How it works](#how-it-works) ·
[Limitations](#limitations)

**Do it:** [Safety rules](#safety-rules) ·
[Check compatibility](#check-compatibility) ·
[What you need](#what-you-need) ·
[Choose a serial](#choose-a-serial) ·
[Tool settings](#tool-settings) ·
[Flash the drive](#flash-the-drive) ·
[Verify the result](#verify-the-result)

**Get help:** [Example](#example-before-and-after) ·
[Revert](#revert-to-the-factory-identity) ·
[Troubleshooting](#troubleshooting) ·
[Common questions](#common-questions)

## The short version

Your PC doesn't look up a drive's serial number anywhere. It asks the drive,
and the drive answers from settings stored alongside its firmware. The
manufacturer wrote those settings at the factory with a tool like this one.
You're running the same step again with different values.

```mermaid
flowchart LR
    A[You type a serial<br>into Begin] --> B[Start MP writes it<br>to the drive]
    B --> C[Power cycle:<br>the drive reloads<br>its settings]
    C --> D[Windows asks:<br>who are you?]
    D --> E[The drive answers<br>with the new serial]
```

The change is stored on the drive itself. It stays after a reboot, a Windows
reinstall or a move to another PC, until someone flashes the drive again.

## What changes and what doesn't

| | After flashing |
|---|---|
| Controller serial number | **Changes** to the value in Begin |
| Model name | **Changes** to whatever you enter |
| Firmware string | **Changes**, but only the text. It doesn't make the firmware newer. |
| PCI and NVMe vendor/device IDs | **Change** to the values you enter |
| SMART counters | **Reset** if Clear SMART is on |
| Your files and partitions | **Erased** |
| Real capacity | Stays the same |
| Wear on the flash chips | Stays the same |
| Namespace IDs (NGUID, EUI-64) | Not set by this tool |
| The label on the drive | Stays the same, so it no longer matches |

## Safety rules

1. **Disconnect every other SSD.** The tool can flash all attached drives,
   whichever one you select. Deselecting a drive in the window isn't enough:
   one run has been seen writing to two drives.
2. **Never flash the drive Windows is running from.** If you start Windows from
   a USB drive, that one stays connected, but never select it.
3. **Shut down before connecting or removing a drive.** Hot-plugging is
   unreliable with this tool.
4. **Record the factory model, serial and firmware before the first flash.**
   Once overwritten, they can't be read back from the drive.
5. **Don't cut power during a flash.** An interrupted write can leave the drive
   unusable until it's successfully flashed again.

## Check compatibility

> **Check the PCI ID before you buy a drive.** Then check the NAND: a matching
> controller alone does not guarantee that the flash will work.

### Requirements

The drive must meet all of these:

| Requirement | Details |
|---|---|
| **Controller** | Silicon Motion SM2263XT. The SM2263EN shares the same PCI ID, but it has DRAM and needs its own firmware package. |
| **PCI ID** | `126F:2263`. Longsys-branded drives show `1D97:2263`: same silicon, different vendor ID. |
| **Interface** | NVMe over PCIe 3.0 x4, in M.2 2280, 2242 or 2230 size. |
| **NAND** | Supported by your firmware package. This is the most common obstacle: a 512 GB drive with BiCS5 NAND, for example, can't use an N38A package. |
| **Capacity** | Included in the firmware package. A 2 TB drive fails with a 1 TB-only package. |
| **Firmware** | Not vendor-locked. The drive must be able to enter ISP mode. |

### Find the PCI ID

In Device Manager, open the drive's controller and go to
**Properties → Details → Hardware Ids**. Or run this in PowerShell:

```powershell
Get-PnpDevice | ? {$_.InstanceId -like "*126F&DEV_2263*"}
```

For Longsys-branded drives, replace `126F` with `1D97`.

### Drives reported to use this controller

Manufacturers often change controllers without changing the model name. Use
this list as a starting point, and always confirm the PCI ID.

| Drive | Note |
|---|---|
| Patriot P300 | Non-US version only (black PCB); the US version (blue PCB) uses a Phison controller |
| Mushkin Helix-L | |
| Mushkin Helix LT | |
| HP EX900 | |
| Lexar NM600 | |
| Transcend MTE110S | |
| GOODRAM PX500 | |
| Silicon Power P34A60 | |
| TC SUNBOW NVMe | |
| Smartbuy Jolt SM63X | |
| AMD Radeon R5 (OEM) | Pulled from prebuilt PCs |
| Zion NFP03 | |
| Kingston NV1 | Varies by revision; later units use a different controller |

Many drives from Netac, KingSpec, Kingshare, aigo, Asgard, Hikvision, Teclast
and unbranded AliExpress sellers also use it. If the PCI ID is `126F:2263` and
the NAND is supported, the drive should be flashable.

## What you need

- A compatible SM2263XT drive.
- An M.2 slot that supports NVMe (PCIe). SATA-only slots and USB adapters
  won't work.
- A separate Windows installation that you don't mind wiping.
- `SM2263XT_MP2` version V1116A or newer.

### The tool used in this guide

| | |
|---|---|
| **Name** | SM2263XT MP2 |
| **Version** | V1116A (shown in the title bar) |
| **File** | `SM2263XT_Mp2.exe`, 1,196,544 bytes |
| **Publisher listed in the file** | Jwnet, Inc. |
| **Digital signature** | None |
| **SHA-256** | `83901E78DF248B83D3A0907FF7A2E4A5ACA43807E058ABF152427F8BFAC4CC19` |

**Download:**
[SM2263XT_MP2_V1116A.zip](https://github.com/Looney3/Looneys-SSD-Spoof/releases/download/tool-v1116a/SM2263XT_MP2_V1116A.zip)

Extract the whole zip and keep the `Mp2bin` folder next to the `.exe`, because
the tool loads `MPISP2263.bin` from it. The tool belongs to its respective
copyright holders and isn't the work of this repo's author.

Because the file isn't signed, Windows can't confirm who made it. To check
whether your copy is identical to the one used here, compare its hash:

```powershell
Get-FileHash .\SM2263XT_Mp2.exe -Algorithm SHA256
```

A match means it's the same file, not that the file is safe. A different hash
may just mean a different version. Either way, scan it and run it only on the
separate Windows installation.

### Backup tool: SM2263XT MPTool

Keep this one as a fallback, for example if MP2 can't flash your drive.

> **🔑 Password to edit the config: two spaces.** Press the spacebar twice, then
> click **OK**. The box may look empty, which is normal.

| | |
|---|---|
| **Name** | SM2263XT MPTool |
| **Version** | V0701B |
| **Package** | `SM2263XT_Intel_N38A_PKGV0701_FWV0628A0` |
| **File** | `SM2263XT_MPTool.exe`, 6,168,064 bytes |
| **Supported NAND** | **Intel N38A only** |
| **Digital signature** | None |
| **SHA-256** | `AC484188BFFE6E7BF173BDDDD472FF54D583EDA252AF9EA34BBD63E2E9F644E7` |

How it differs from MP2:

- **It's the full production package.** It comes with its own controller
  firmware, so it can replace the drive's firmware as well as its identity.
- **It only suits N38A drives.** Don't use this package on a drive with other
  NAND, such as Toshiba BiCS5. The controller can match and the flash can still
  fail or leave the drive unusable.
- **The same safety rules apply.** It can flash every attached drive and it
  erases them, so leave only the target connected.

#### Where to find other versions

Each MPTool package is built for particular NAND, so drives with other chips
need a different version. These sites list many of them:

| Site | What's there |
|---|---|
| [usbdev.ru: SM2263XT MPTool](https://www.usbdev.ru/files/smi/sm2263xtmptool/) | Many versions, including the exact package above |
| [ITHO Flash: SM2263XT](https://flash.itho.cn/MPTool/SMI/SM2263XT/) | More than 100 SM2263XT tools and firmware packages, with the NAND they support |

To choose one, **match the NAND first**, then the capacity. The NAND is usually
in the file name: `SM2263XT_Intel_N38A_PKGV0701_FWV0628A0` is for Intel N38A.
The newest version isn't the right one if it's for different chips.

> These are third-party sites, not official Silicon Motion downloads. Scan
> everything you download before you run it.

The step-by-step instructions below are for MP2. The screens and settings in
this tool are different.

## Choose a serial

The tool will write any serial you give it, so you need a system that never
produces the same one twice. This guide uses 20 digits in three parts:

    26 12 27   42   000000000001
    └──────┘   └┘   └──────────┘
      date    owner    counter
     YYMMDD    01-99   12 digits

    Written together: 26122742000000000001

| Part | What it means | When it changes |
|---|---|---|
| **Date** | The day you flash the drive | Each day |
| **Owner** | Two digits you pick, from `01` to `99` | Never. Keep the same pair. |
| **Counter** | Which drive this is | Up by one for every drive |

For owner 42, three drives flashed on 2026-12-27 would be:

| Drive | Serial |
|---|---|
| First | `26122742000000000001` |
| Second | `26122742000000000002` |
| Third | `26122742000000000003` |

### Turn the serial into tool settings

The tool doesn't have one serial box. It has four fields that work together:

| Field | What it does | Value for the first drive |
|---|---|---|
| **Length** | How many characters the serial has | `20` |
| **Begin** | The serial the next drive gets | `26122742000000000001` |
| **End** | The highest serial the tool may use | `26122742999999999999` |
| **Mask** | Which digits may change. `#` can change; anything else is fixed. | `26122742############` |

It works this way because factories flash drives in batches. The tool gives the
first drive the Begin value, then counts up. You're flashing one drive at a
time, so **Begin is the serial your drive will get**.

After a flash, Begin may already show the next number. Don't rely on it: check
it against your ledger every time.

### Keep a ledger

Write every serial in [`serial-ledger.csv`](serial-ledger.csv) **before** you
flash, then update its status afterwards:

```csv
date,serial,owner_tag,drive,capacity,model,status,notes
2026-12-27,26122742000000000001,42,Drive A,1TB,PCIe SSD 1TB,PENDING,
```

| Status | Meaning |
|---|---|
| `PENDING` | Reserved, not flashed yet |
| `LIVE` | On a drive now, and verified |
| `REPLACED` | Was on a drive that has since been given a new serial |
| `FAILED` | The flash didn't finish. Don't reuse this serial. |

> **Edit the ledger in Notepad, not Excel.** Excel turns a 20-digit serial into
> `2.61227E+19` and permanently loses the last digits when you save.

## Tool settings

![SM2263XT MP2 V1116A window with two drives detected](images/mptool-window.png)

*SM2263XT MP2 V1116A. Use this image for the layout only: take Begin, End and
Mask from the section above, and connect just one target drive.*

The top half holds the values that will be **written**. The list at the bottom
shows what each drive reports **now**. In this image, the two drives report
serials ending in `07` and `08`, and Begin is ready to write `09`.

Tick the box beside each field you want to write.

| Field | Value | Notes |
|---|---|---|
| Model | `PCIe SSD 1TB` | Up to 40 characters. Use the drive's real capacity, especially if you might sell it. |
| Serial No. | `Normal SN` | Leave the dropdown as it is. |
| Length | `20` | Must match the length of Begin and End. |
| FW Rev | `SN12347` | Up to 8 characters. |
| PCI-VID | `126F` | Silicon Motion |
| PCI-DID | `2263` | SM2263XT |
| PCI-SVID | `126F` | |
| PCI-SSID | `2263` | |
| NVMe-VID | `126F` | |
| NVMe-SVID | `126F` | **Not `2263`.** This is the most common mistake, and it gives the controller the wrong SSVID. |
| Clear SMART | On | Resets the hours and wear data. Spare may read 0% with a critical warning until the next reboot. |
| Unformat | Off | Off means the drive **is** formatted. |
| Fix Smart Temperature | `38` | Cosmetic. The drive will always report this temperature, even if it overheats. |
| Don't power off | On | |
| Enable BarCode Input | Off | |

## Flash the drive

### 1. Record what the drive is now

Back up its files. Then save its current identity with the read-only script in
this repo:

```powershell
powershell -ExecutionPolicy Bypass -File .\read-identity.ps1 > identity-before.txt
```

Open `identity-before.txt` and check that it lists the drive's serial, model
and firmware. Keep a copy somewhere other than the drive you're flashing. If
this is the drive's first flash, it's your only way back to the factory
identity.

### 2. Leave only the target connected

Shut down, disconnect power and remove every other SSD. Start Windows and
check what's connected:

```powershell
Get-Disk | Format-Table Number, FriendlyName, BusType, Size
```

You should see your target and the drive Windows runs from, and nothing else.
Identify the target by its **size**, because names can be changed. **If
anything else is listed, stop and remove it.**

### 3. Reserve a serial

Take the next unused number from your ledger and add it as `PENDING`.

### 4. Fill in the tool

Open the tool as administrator. Click **Scan Device** if the drive isn't
listed, then enter the [settings above](#tool-settings).

### 5. Check everything once more

Nothing has been written yet. This is the last point where you can back out.

- [ ] Only the target drive is listed, and its capacity is right.
- [ ] **Begin** is the serial you just reserved.
- [ ] **End** and **Mask** start with the same 8 digits as Begin.
- [ ] **Length** is `20`.
- [ ] **NVMe-SVID** is `126F`.
- [ ] Your files are backed up.

### 6. Start

Click the drive's row to highlight it, then click **Start MP**. Leave the PC
alone until the progress reaches 100% and the tool reports a pass.

### 7. Power cycle

Close the tool, shut down and start the PC again. If the old serial still
shows, shut down fully, disconnect power for a few seconds and try again.

### 8. Verify, then update the ledger

Follow [Verify the result](#verify-the-result). If it matches, change
`PENDING` to `LIVE`, and mark the drive's previous serial `REPLACED`.

The drive is blank now. Create a partition in **Disk Management** before you
use it.

**If the flash fails,** mark that serial `FAILED` and start again from step 3
with the next number.

## Verify the result

### On Windows

Run the script again:

```powershell
powershell -ExecutionPolicy Bypass -File .\read-identity.ps1
```

You should see something like this:

    Disk 0  (512 GB)
      Serial (SN)      26122600000000000007
      Model (MN)       PCIe SSD 1TB
      Firmware (FR)    SN12347
      VID / SSVID      126F / 126F
      Windows shows    26122600000000000007_00000001.

**Serial (SN)** is the one that matters. It comes straight from the controller.
**Windows shows** can be different, and that doesn't mean the flash failed:
[here's why](#why-windows-may-show-a-different-serial).

### On Linux

With `nvme-cli` installed, replace `X` with the drive number:

```sh
sudo nvme id-ctrl /dev/nvmeXn1
```

### What to check

- The serial (`sn`) is exactly the one you reserved.
- The model (`mn`) and firmware (`fr`) match what you entered.
- `vid` and `ssvid` are both `126f`.

## Example: before and after

![Controller serials before and after reflashing](images/before-after-serials.png)

| Drive | Before | After |
|---|---|---|
| Disk 0, 512 GB | `26122600000000000003` | `26122600000000000007` |
| Disk 1, 1 TB | `26122600000000000004` | `26122600000000000008` |

Here's how to read those serials:

- **`261226` stays the same** because every flash happened on 2026-12-26.
- **The owner digits are `00`** because these drives were flashed before the
  owner scheme existed. Yours should be `01` to `99`.
- **The last digit went from 3 to 7, not 3 to 4,** because the numbers in
  between were used for other flashes. Gaps are fine. Repeats aren't.
- **The model and firmware didn't change.** The same values were written again,
  so only the serial looks different.

"Before" is an earlier reflash, not the factory identity.

## How it works

An SSD's identity isn't etched into the controller. The model, serial and
firmware string are data the firmware hands over when the host asks. Change
the stored data and the drive introduces itself differently, on any PC and
under any OS.

### Where the identity lives

At startup the NVMe driver sends an Identify Controller command (opcode `06h`,
CNS `01h`). The drive answers with a 4,096-byte structure, and the fields sit
at fixed offsets:

| Bytes | Field | Contents | On the example drives |
|---|---|---|---|
| 0–1 | VID | PCI vendor ID | `6F 12` |
| 2–3 | SSVID | PCI subsystem vendor ID | `6F 12` |
| 4–23 | SN | Serial, 20 ASCII characters | `26122600000000000007` |
| 24–63 | MN | Model, 40 ASCII characters | `PCIe SSD 1TB`, padded with spaces |
| 64–71 | FR | Firmware revision, 8 ASCII characters | `SN12347`, padded with one space |
| 73–75 | IEEE | Manufacturer OUI | `00 00 00` on Disk 0 |

Most of the tool's rules fall out of this table. The serial scheme is 20 digits
because SN is 20 bytes. The firmware string stops at 8 characters because FR is
8 bytes. `126F` shows up in a raw dump as `6F 12` because NVMe integers are
little-endian.

It also explains the NVMe-SVID trap. SSVID holds a *vendor* ID, and the spec
wants it to match the subsystem vendor ID in PCI configuration space. `2263` is
a *device* ID. The tool accepts it happily, and you end up with a drive whose
two descriptions of itself disagree.

### What the tool does

MP stands for mass production: this is factory software, built to turn bare
boards into working drives. ISP is in-system programming, the mode in which the
controller accepts code and configuration from the host instead of behaving
like a normal disk.

A normal format only touches the logical side of the drive. The MP tool works a
layer below that, on the firmware's own configuration, and with **Unformat** off
it also rebuilds the drive's internal layout.

That is what costs you the data. NAND can't be overwritten in place, so the
controller constantly writes to fresh pages and keeps a map from logical
addresses to physical ones, called the flash translation layer. Throw that map
away and whatever is still in the cells has no address. Assume recovery isn't
an option.

### Why the NAND matters more than the controller

The controller drives the flash directly, so its firmware has to know the
flash: page and block geometry, plane count, command set, timings, read-retry
values and how much error correction it needs. Intel N38A and Toshiba BiCS5
differ on enough of these that firmware for one can't run the other.

The PCI ID tells you which controller you have. It says nothing about the chips
beside it, which is how two drives with the same `126F:2263` ID can need
different packages.

The XT is also DRAM-less. It borrows system memory for part of its mapping
table through NVMe's Host Memory Buffer. Both example drives ask for 64 MiB
(HMPRE = 16,384 units of 4 KiB). The SM2263EN has its own DRAM, so its firmware
starts from a different assumption about where the map lives.

### Why Windows may show a different serial

There is more than one identifier in play. SN belongs to the controller. NGUID
and EUI-64 belong to the *namespace*, the block of storage the controller
exposes, and come from a separate Identify Namespace structure at bytes 104–119
and 120–127.

Windows prefers the namespace identifiers when they exist. When they're blank,
it builds an ID from the vendor ID, model and serial. The two example drives
land on opposite sides of that:

- **Disk 0** has a zeroed NGUID and EUI-64, so Windows shows an ID based on the
  controller serial.
- **Disk 1** has a non-zero NGUID, so Windows shows that instead. The reflash
  changed its controller serial, but the NGUID stayed the same.

So if Windows shows the wrong serial, the flash hasn't necessarily failed. Read
SN from Identify Controller before you do it again.

### Why the capacity doesn't change

Capacity isn't a label. It comes from NSZE, a 64-bit block count in the first 8
bytes of Identify Namespace:

    Disk 0    1,000,215,216 blocks × 512 bytes =   512,110,190,592 bytes
    Disk 1    2,000,409,264 blocks × 512 bytes = 1,024,209,543,168 bytes

The model name is 40 bytes of text that nothing checks against that number.
Disk 0 can call itself `PCIe SSD 1TB` all day and still run out of room at
512 GB.

### What Clear SMART does

SMART data is a log the firmware keeps about itself: hours, power cycles, data
written, spare blocks, wear. Clearing it resets the counters and leaves the
flash exactly as worn as it was. A cleared drive showing 1 hour isn't new. It
has forgotten.

The 0% spare reading fits the same picture. The host works from whatever the
log says, and a spare value below the drive's threshold sets bit 0 of the
Critical Warning field.

## Limitations

This tool can't change the following:

| Item | What you'll usually see |
|---|---|
| IEEE OUI | Often `000000` |
| NGUID / EUI-64 | Often all zeros |
| SUBNQN | A stock `nqn.*.siliconmotion` string on some firmware |
| Power states | PS0 only, no APST |
| Firmware slots | 1 |
| Namespace management | Not supported, so **the capacity can't be changed** |

Renaming a drive doesn't change its size. A 512 GB drive named `1TB` still
reports 512,110,190,592 bytes, so tell drives apart by capacity, not by name.

## Revert to the factory identity

Flash the drive again with the factory model, serial and firmware string you
recorded. Set **Length** to match the factory serial, which may not be 20
characters. If the drive shipped without an OUI or NGUID, there is nothing to
restore for those.

## Troubleshooting

| Problem | Likely cause | What to do |
|---|---|---|
| Drive isn't listed | It isn't in ISP mode, or it's in a USB adapter | Fit it in an M.2 NVMe slot and scan again |
| Spare is 0% with a critical warning | Clear SMART was on | Reboot and check again |
| Two drives have the same serial | Begin wasn't changed between flashes | Reflash one with the next unused serial |
| SSVID reads `2263` | NVMe-SVID was set to the device ID | Set it to `126F` and reflash |
| Flash fails at 0% | The firmware package doesn't match the NAND | Use a package that supports the drive's NAND |

## Common questions

**Is the change permanent?**
Yes, until the drive is flashed again. Formatting it or reinstalling Windows
doesn't bring the old serial back.

**Can I change the serial without losing my files?**
Assume not. Back up first and treat every flash as a full erase.

**Does this make the drive bigger or newer?**
No. Capacity, speed and wear depend on the hardware. A new name and reset
counters only change what the drive reports.

**Why can't two drives share a serial?**
Windows, backup software and your own ledger use serials to tell drives apart.
Duplicates can make them treat two drives as one.

**Can I sell a reflashed drive?**
Name it with its real capacity, and tell the buyer that it was reflashed and
that its SMART counters were reset. Don't use another brand's name.

**Will the warranty still work?**
Don't count on it. The serial no longer matches the label or the maker's
records.
