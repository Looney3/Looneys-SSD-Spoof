# SM2263XT SSD Identity Reflash — Field Guide

Rewrite the model, serial, firmware string and controller IDs on an
SM2263XT-based NVMe drive so it presents as a generic `PCIe SSD`.

## Reference images

### The tool

![SM2263XT MP2 V1116A window with two drives detected](images/mptool-window.png)

SM2263XT MP2 V1116A with Clear SMART checked. This shows the layout; for the
Begin, End and Mask values to use, follow the serial scheme below.

### Serials before and after

![Controller serials before and after reflashing](images/before-after-serials.png)

| Drive | Before | After |
|---|---|---|
| Disk 0, 512 GB | `26122600000000000003` | `26122600000000000007` |
| Disk 1, 1 TB | `26122600000000000004` | `26122600000000000008` |

Model (`PCIe SSD 1TB`) and firmware (`SN12347`) are the same in both readings.
"Before" is an earlier reflash, not the factory identity.

## Before you buy: drive compatibility

> **1. Check the PCI ID first**, before anyone buys a drive.
>
> **2. A controller match alone does not guarantee success.** Ask the NAND
> question too: does the firmware package support this drive's NAND?

### Drive requirements (all must be true)

- **Controller: Silicon Motion SM2263XT.** Not the SM2263EN — same PCI ID,
  but EN has DRAM and needs an EN firmware package.
- **PCI ID `126F:2263`.** Check in Device Manager → the drive → Details →
  Hardware Ids, or run:

  ```powershell
  Get-PnpDevice | ? {$_.InstanceId -like "*126F&DEV_2263*"}
  ```

  Longsys-branded ones show `1D97:2263` instead — same silicon, different
  vendor ID.
- **NVMe over PCIe 3.0 x4, M.2 2280/2242/2230.** Fitted to a real slot,
  never a USB adapter.
- **NAND the firmware package actually supports.** This is the real gate,
  and it's why the 512 GB BiCS5 drive couldn't go through the N38A package.
  Controller match is necessary but not sufficient.
- **Capacity within the package's firmware set.** A 2 TB drive on a
  1 TB-only package fails.
- **No vendor-locked firmware** that refuses ISP mode.

### Documented drives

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
| AMD Radeon R5 (OEM) | Pulled from prebuilts |
| Zion NFP03 | |
| ADATA XPG SX7000 | Some revisions |
| Crucial P2 | Revision-dependent — later units use a different controller |
| Kingston NV1 | Revision-dependent, same reason |

Plus the large unlisted tail: Netac, KingSpec, Kingshare, aigo, Asgard,
Hikvision, Teclast and most no-name M.2 drives from AliExpress. Any of them
with `126F:2263` will take a flash if the NAND is supported.

## Requirements

- A drive with an SM2263XT controller (PCI ID 126F:2263).
- A dedicated Windows install you don't mind wiping.
- `SM2263XT_MP2` V1116A or newer.
- The drive fitted directly to a SATA/M.2 slot, NOT through a USB adapter.

## Non-negotiable safety rules

1. **Remove every other drive** before flashing. The tool flashes all
   attached drives regardless of what you select.
2. **Never select the drive Windows boots from.**
3. Power off between fitting drives. Hot-plug is unreliable here.
4. Record the factory model, serial and firmware BEFORE the first flash.
   Once overwritten they are gone.

## Serial scheme

20 characters, all digits:

    YYMMDD  OO  NNNNNNNNNNNN
    └────┘  └┘  └──────────┘
    date    owner  counter

- `OO` = pick any 2 digits 01-99. Yours alone.
- Counter starts at `000000000001` and increments per drive.
- The whole prefix goes **literally** into the Mask, so it stays fixed and
  a batch can never spill into another prefix.

Example, date 2026-12-27, owner 42:

| Field  | Value                  |
|--------|------------------------|
| Length | `20`                   |
| Begin  | `26122742000000000001` |
| End    | `26122742999999999999` |
| Mask   | `26122742############` |

Keep a ledger. Never reissue a number.

## Fields

| Field        | Value      | Notes |
|--------------|------------|-------|
| Model        | `PCIe SSD 1TB` | Or any string you like. Match it to the real capacity if selling. |
| Serial No.   | `Normal SN` | Dropdown. Leave as-is. |
| Length       | `20`       | Must equal the Begin/End length. |
| FW Rev       | `SN12347`  | Any 8 characters. |
| PCI-VID      | `126F`     | Silicon Motion. |
| PCI-DID      | `2263`     | SM2263XT. |
| PCI-SVID     | `126F`     | |
| PCI-SSID     | `2263`     | |
| NVMe-VID     | `126F`     | |
| NVMe-SVID    | `126F`     | **Must be 126F. `2263` here is the classic mistake** — it lands in the controller's SSVID field and is wrong. |
| Clear SMART  | on         | On resets hours/wear but drops spare to 0% and raises a critical warning. Clears on next reboot. |
| Unformat     | off        | Off means it formats. |
| Fix Smart Temperature | `38` | Cosmetic. Pins the reading forever. |
| Don't power off | on      | |
| Enable BarCode | off      | |

## Procedure

1. Power off. Fit the target drive only.
2. Boot. Open the tool.
3. Load the config, then set **Begin** by hand from your ledger.
4. Check NVMe-SVID is `126F` and Length is `20`. This is where it goes wrong.
5. Click the drive row so it highlights.
6. **Start MP.** Wait for completion.
7. Power off, reboot.
8. Verify (below) before the drive goes back into service.

## Verify

    nvme id-ctrl /dev/nvmeXn1

Expect: Model, SN, FR as set; `vid 126f`, `ssvid 126f`.

Confirm the serial on the drive matches your ledger entry.

## Expected residue

These cannot be set with this tool and will read as follows:

- IEEE OUI — often `000000`
- NGUID / EUI-64 — all zeros
- SUBNQN — a stock `nqn.*.siliconmotion` string on some firmware
- Power states — PS0 only, no APST
- Firmware slots — 1
- Namespace management — absent, so **capacity cannot be changed**

A 512 GB drive labelled `1TB` still reports 512,110,190,592 bytes. Tell
drives apart by size, not by name.

## Revert

Reflash with the factory model/serial/firmware. No OUI or NGUID to restore
if the drive shipped without them.

## Troubleshooting

| Symptom | Cause |
|---|---|
| Drive not listed | Not in ISP mode, or behind a USB adapter |
| Spare 0%, critical warning | Clear SMART was ticked. Reboot. |
| Two drives, same serial | Begin not changed between runs |
| SSVID reads `2263` | NVMe-SVID left at the DID value |
| Flash fails at 0% | Wrong flash profile for the chips |
