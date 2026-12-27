# SM2263XT SSD Identity Reflash — Field Guide

Rewrite the model, serial, firmware string and controller IDs on an
SM2263XT-based NVMe drive so it presents as a generic `PCIe SSD`.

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
| Clear SMART  | off        | On resets hours/wear but drops spare to 0% and raises a critical warning. Clears on next reboot. |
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
