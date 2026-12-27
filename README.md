# SM2263XT SSD Identity Reflash Guide

How to change the model name, serial number, firmware string and controller
IDs on an NVMe SSD that uses the Silicon Motion SM2263XT controller.

> **⚠️ Flashing erases the drive.** Back up anything you want to keep, and
> read the safety rules before you open the tool.

**Contents:** [Safety rules](#safety-rules) ·
[Check compatibility](#check-compatibility) ·
[What you need](#what-you-need) ·
[Choose a serial](#choose-a-serial) ·
[Tool settings](#tool-settings) ·
[Flash the drive](#flash-the-drive) ·
[Verify the result](#verify-the-result) ·
[Example](#example-before-and-after) ·
[Limitations](#limitations) ·
[Revert](#revert-to-the-factory-identity) ·
[Troubleshooting](#troubleshooting)

## Safety rules

1. **Disconnect every other SM2263XT drive.** The tool can flash all attached
   drives, whichever one you select.
2. **Never flash the drive Windows is running from.**
3. **Shut down before connecting or removing a drive.** Hot-plugging is
   unreliable with this tool.
4. **Record the factory model, serial and firmware before the first flash.**
   Once overwritten, they can't be read back from the drive.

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
| Patriot P300 | |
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
| ADATA XPG SX7000 | Some revisions |
| Crucial P2 | Varies by revision; later units use a different controller |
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

## Choose a serial

Each serial is 20 digits long and has three parts:

    YYMMDD  OO  NNNNNNNNNNNN
    └────┘  └┘  └──────────┘
    date    owner  counter

- **Date:** the day you flash the drive.
- **Owner:** any two digits from `01` to `99`. Pick one pair and keep it.
- **Counter:** starts at `000000000001` and goes up by one for each drive.

For example, for owner 42 on 2026-12-27:

| Field | Value |
|---|---|
| Length | `20` |
| Begin | `26122742000000000001` |
| End | `26122742999999999999` |
| Mask | `26122742############` |

Enter the date and owner digits in the Mask exactly as shown. This locks the
prefix so that only the counter can change.

Record every serial in [`serial-ledger.csv`](serial-ledger.csv), and never use
the same one twice.

## Tool settings

![SM2263XT MP2 V1116A window with two drives detected](images/mptool-window.png)

*SM2263XT MP2 V1116A. Use this image for the layout only: take Begin, End and
Mask from the section above, and connect just one drive.*

| Field | Value | Notes |
|---|---|---|
| Model | `PCIe SSD 1TB` | Any name you like. If you're selling the drive, use its real capacity. |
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

1. Shut down the PC and connect only the drive you want to flash.
2. Start Windows and open the tool as administrator.
3. Load your config, then enter the next unused serial from your ledger in
   **Begin**.
4. Check that **Length** is `20`, **NVMe-SVID** is `126F`, and **End** and
   **Mask** use the same prefix as Begin.
5. Click the drive's row to highlight it, and confirm its capacity and current
   serial.
6. Click **Start MP** and wait for it to reach 100%. Don't turn off the PC.
7. Shut down, then start the PC again.
8. [Verify the result](#verify-the-result), then add the serial to your ledger.

## Verify the result

On Linux, run this with `nvme-cli`, replacing `X` with the drive number:

```sh
nvme id-ctrl /dev/nvmeXn1
```

Check that:

- the model (`mn`), serial (`sn`) and firmware (`fr`) match what you entered;
- `vid` and `ssvid` are both `126f`;
- the serial matches your ledger entry.

## Example: before and after

![Controller serials before and after reflashing](images/before-after-serials.png)

| Drive | Before | After |
|---|---|---|
| Disk 0, 512 GB | `26122600000000000003` | `26122600000000000007` |
| Disk 1, 1 TB | `26122600000000000004` | `26122600000000000008` |

The model (`PCIe SSD 1TB`) and firmware (`SN12347`) are the same in both
readings. "Before" shows an earlier reflash, not the factory identity. These
serials also predate the owner digits described above.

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
