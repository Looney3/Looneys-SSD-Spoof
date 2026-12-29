<p align="center">
  <img src="images/banner.png" alt="Looney's SSD Spoof: rewrite the identity of an SM2263XT NVMe drive" width="100%">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/controller-SM2263XT-7C5CFF?style=for-the-badge" alt="Controller: SM2263XT">
  <img src="https://img.shields.io/badge/interface-NVMe-4A30B8?style=for-the-badge" alt="Interface: NVMe">
  <img src="https://img.shields.io/badge/spoof_works_on-any_OS-2ea87a?style=for-the-badge" alt="Spoof works on any OS">
  <img src="https://img.shields.io/badge/flash_tool-Windows-1f1f2e?style=for-the-badge" alt="Flash tool runs on Windows">
  <img src="https://img.shields.io/badge/tool-MP2_V1116A-9880FF?style=for-the-badge" alt="Tool: MP2 V1116A">
</p>

# 🛸 Looney's SSD Spoof

> [!TIP]
> ### 🛒 Not sure which drive to buy?
> 💬 **Add me on Discord: `jloonster`** and send me a DM. I'll help you pick a good one. My help is **$20**.
>
> 💸 PayPal · Cash App · Venmo · BTC

**Your SSD's serial number is just a setting. Here's how to change it.**

This guide rewrites the serial, model name, firmware string and controller IDs
on NVMe drives with the Silicon Motion SM2263XT controller. It covers every
click, then shows you what's happening inside the drive, down to the byte.

> [!NOTE]
> 🌍 **The spoof works on every platform.** You only need Windows to run the flash
> tool. The new serial is stored on the drive itself, so Windows, Linux, macOS and
> anything else that reads the drive will see it.

> [!CAUTION]
> **Flashing erases the drive.** Back up anything you want to keep, and read
> the [safety rules](#-safety-rules) before you open the tool.

| 🧠 Understand it | 🚀 Do it | 🆘 Get help |
|---|---|---|
| [The short version](#-the-short-version) | [Safety rules](#-safety-rules) | [Troubleshooting](#-troubleshooting) |
| [What changes](#-what-changes-and-what-doesnt) | [Check compatibility](#-check-compatibility) | [Common questions](#-common-questions) |
| [Before and after](#-example-before-and-after) | [What you need](#-what-you-need) | [Go back to factory](#-revert-to-the-factory-identity) |
| [How it works](#-how-it-works) | [Choose a serial](#-choose-a-serial) | [MP2 won't flash my drive](#-compatible-drive-but-mp2-doesnt-work) |
| [Limitations](#-limitations) | [Tool settings](#-tool-settings) | |
| | [Flash the drive](#-flash-the-drive) | |
| | [SSD Identifiers](#-ssd-identifiers) | |
| | [Verify the result](#-verify-the-result) | |

## ⚡ The short version

When a computer wants a drive's serial number, it asks the drive. The drive
answers with whatever is stored in its settings.

The factory wrote those settings with a tool like this one. You're running the
same step again, with your own values.

```mermaid
flowchart LR
    A[⌨️ You type a serial<br>into Begin] --> B[💾 Start MP writes it<br>to the drive]
    B --> C[🔌 Power cycle:<br>the drive reloads<br>its settings]
    C --> D[🖥️ Any OS asks:<br>who are you?]
    D --> E[✨ The drive answers<br>with the new serial]
```

The new identity lives on the drive itself. Reboot, reinstall Windows, move it
to another PC: it stays until someone flashes the drive again.

## 🔄 What changes and what doesn't

| | After flashing |
|---|---|
| 🔢 Controller serial number | ✅ **Changes** to the value in Begin |
| 🏷️ Model name | ✅ **Changes** to whatever you enter |
| 📝 Firmware string | ✅ **Changes**, but only the text. The firmware isn't any newer. |
| 🪪 PCI and NVMe vendor/device IDs | ✅ **Change** to the values you enter |
| 📊 SMART counters | 🔄 **Reset** if Clear SMART is on |
| 📁 Your files and partitions | 💥 **Erased** |
| 📦 Real capacity | ❌ Stays the same |
| 🔋 Wear on the flash chips | ❌ Stays the same |
| 🧬 Namespace IDs (NGUID, EUI-64) | ❌ Not set by this tool |
| 🩹 The label on the drive | ❌ Stays the same, so it no longer matches |

## 🛑 Safety rules

> [!WARNING]
> Most disasters with this tool come down to flashing the wrong drive. These
> five rules prevent that.

1. 🔌 **Only leave drives in the PC that you want flashed and erased.** The tool
   can flash every attached drive, whichever one you select. Deselecting a
   drive in the window isn't enough: one run has been seen writing to two.
2. 🪟 **Never flash the drive Windows is running from.** With the
   [recommended setup](#the-setup-i-recommend), that's your USB drive. Leave it
   connected, but never select it.
3. 📴 **Shut down before connecting or removing a drive.** Hot-plugging is
   unreliable with this tool.
4. 📝 **Record the factory model, serial and firmware before the first flash.**
   Once overwritten, they can't be read back from the drive.
5. ⚡ **Don't cut power during a flash.** An interrupted write can leave the
   drive unusable until it's successfully flashed again.

## 🔍 Check compatibility

> [!IMPORTANT]
> **Check the PCI ID before you buy a drive.** Then check the NAND: a matching
> controller gets you halfway, not all the way.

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
| **EUI-64 (EUID) and NGUID** | Both all zeros: `00000...` |

> [!WARNING]
> **The EUI and NGUID of the SSD you buy need to be all zeros (`00000...`).** Most
> consumer drives won't work, because they come with their own IDs and this tool
> can't change them. If yours aren't all zeros, you need to get a designated spoof
> drive: one confirmed to have both blank.
> [Why it matters](#why-windows-may-show-a-different-serial).

### Why some drives have these IDs and others don't

The EUI and NGUID are written by whoever makes the drive, not by the controller
chip. If the maker doesn't fill them in, they stay at zero and the drive still
works.

| Drive | What you'll usually find | Why |
|---|---|---|
| **Big consumer brands** | Their own unique IDs | The IDs are built from a number registered to the company, and the factory gives every drive a different one |
| **Cheap, unbranded or white-label drives** | Often all zeros | The maker may not have a registered number, or skips the step to save time |

This is only a pattern, not a rule. Two drives with the same controller, or even
the same model name, can be different because the factory settings changed between
batches. That's why you check the exact drive.

### Ask the seller before you buy

Buying used? Message the seller first. Copy and paste this:

```text
Hi! Before I buy, could you check this SSD's IDs for me? It takes a minute.

1. Put the SSD in a Windows PC, in an M.2 slot (not a USB adapter).
2. Right-click Start and open Terminal or PowerShell.
3. Paste this and press Enter:

Get-PhysicalDisk | Format-List FriendlyName, SerialNumber, UniqueId

4. Send me a screenshot of the result.

Thanks!
```

Then find the drive in the screenshot and compare:

| What you see | What it means |
|---|---|
| `UniqueId` is `eui.` followed by numbers and letters that aren't all zeros, like `eui.0025385B11401234` | ❌ **Don't buy it.** It has its own ID. |
| `SerialNumber` is in groups that aren't all zeros, like `0025_385B_1140_1234.` | ❌ **Don't buy it.** That's the same ID. |
| Neither of those, or only zeros after `eui.` | 🟡 **Looks good.** Do the full check below to be sure. |
| The seller won't check | ⚠️ Only buy if you can return it. |

**The full check:** open [SSD Identifiers](#-ssd-identifiers) with the drive in an
M.2 slot. **NGUID** and **EUI-64** should both say `blank (all zeros)`. Do this as
soon as the drive arrives, before you flash it, so you can still send it back.

Seller uses Linux? This shows both IDs directly. Replace `X` with the drive number:

```sh
sudo nvme id-ns /dev/nvmeXn1 | grep -E "nguid|eui64"
```

> [!NOTE]
> A screenshot of one drive only covers that drive. Another one of the same model
> can be different, so ask for the exact drive you'll get.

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

## 🧰 What you need

- A compatible SM2263XT drive.
- An M.2 slot in your PC that supports NVMe (PCIe). SATA-only slots and USB
  adapters won't work for the drive you're flashing.
- **A second SSD used only for spoofing,** with its own copy of Windows.
- A USB enclosure for that second SSD.
- `SM2263XT_MP2` version V1116A or newer.

### The setup I recommend

**Keep one SSD just for spoofing.** Put a clean Windows on it, put it in a USB
enclosure, and use it for nothing else. The drives you're flashing stay inside
the PC.

```mermaid
flowchart LR
    U[🔌 USB enclosure<br>Dedicated spoofing SSD<br>Windows + the tools] -->|boots the PC| P[🖥️ Your PC]
    P --> S1[💾 M.2 slot<br>SSD to flash]
    P --> S2[💾 M.2 slot<br>SSD to flash]
```

| | Where it goes | Why |
|---|---|---|
| **SSD you're flashing** | Inside the PC, in an M.2 slot | The tool can't flash it through a USB enclosure |
| **Spoofing Windows + tools** | USB enclosure | It isn't one of the drives being flashed, and it unplugs when you're done |

Why it's worth it:

- **No taking the PC apart.** If every SSD inside the PC is one you want to
  flash, plug in the USB drive, boot from it and go.
- **Your normal Windows stays separate.** These tools are unsigned and run as
  administrator, so keep them away from your everyday files and accounts.
- **It survives the flash.** The Windows you're running, your ledger and your
  saved serials are on the USB drive, not on the drive being erased.

> [!CAUTION]
> **Got an SSD inside the PC that you want to keep?** Take it out before you open
> the tool. Some motherboards let you turn off an M.2 slot in the BIOS instead.
> If yours does, check that the drive no longer shows up in Windows.

**What to buy**

| Part | What to look for |
|---|---|
| **USB enclosure** | [RSHTECH RSH-329 on Amazon](https://www.amazon.com/dp/B098WB64XL): tool-free, USB 10 Gbps, Realtek RTL9210B chip. The setup in this guide uses an enclosure from the same Realtek RTL9210 family. |
| **Small SSD for Windows** | 128 GB is enough. It doesn't need to be an SM2263XT. |

If that enclosure is sold out, look for any **NVMe** enclosure with an
**RTL9210B** chip. SATA-only ones won't fit an NVMe drive.

**How to set it up**

1. Put the small SSD in the enclosure and plug it in.
2. Download [Rufus](https://rufus.ie/en/) and a Windows 11 ISO from Microsoft.
3. In Rufus, select the USB drive and the ISO, then choose **Windows To Go**
   under *Image option*. This erases the USB drive, so check you picked the
   right one. If your drive isn't listed, turn on *List USB Hard Drives*.
4. Restart, open your PC's boot menu (often F8, F11 or F12) and pick the USB
   drive.
5. Copy the tools onto it. Before you flash, always check that Windows is
   running from the USB drive.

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

> [!TIP]
> **Already have a compatible drive, but MP2 won't flash it?** See
> [Compatible drive, but MP2 doesn't work?](#-compatible-drive-but-mp2-doesnt-work)
> at the bottom for the other tools and which NAND each one needs.

## 🔢 Choose a serial

The tool will write any serial you give it, so the hard part is never using the
same one twice. This guide solves that with 20 digits in three parts:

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
first drive the Begin value, then counts up. If you flash one drive, **Begin is
the serial it will get**. If you flash two, the second should get the next
number up, so reserve one serial per drive.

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

> [!WARNING]
> **Edit the ledger in Notepad, not Excel.** Excel turns a 20-digit serial into
> `2.61227E+19` and permanently loses the last digits when you save.

## 🔧 Tool settings

![Example of the SM2263XT MP2 V1116A window with ten drives listed](images/mptool-example.png)

*SM2263XT MP2 V1116A. Disks 3 to 10 were added to this picture as examples. Use it
for the layout only, and take Begin, End and Mask from the section above. Every
drive in the list could be flashed and erased.*

The top half holds the values that will be **written**. The list at the bottom
shows what each drive reports **now**, one row per drive. Capacity is the real
size, so use it to tell drives apart: Disk 1 is named `1TB` but is really 512 GB.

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

## 🚀 Flash the drive

![Five steps: save, set, stop and check, flash, prove it](images/steps.png)

> [!IMPORTANT]
> 🏁 **You're not done when the flash finishes. You're done when every drive says
> `PROFILE OK`.** A drive can flash without errors and still have a wrong ID.

### 1. Record what the drive is now

Back up its files. Then open [SSD Identifiers](#-ssd-identifiers) and click
**1. Save BEFORE**. It saves every drive's current serial and IDs to a text file
in your Downloads folder.

If this is the drive's first flash, keep a copy of that file somewhere safe.
It's your only way back to the factory identity.

### 2. Check what's connected

Every SSD inside the PC should be one you want to flash. If not, shut down and
remove the others. Start Windows from your USB drive and check:

```powershell
Get-Disk | Format-Table Number, FriendlyName, BusType, Size
```

You should see the drives you're flashing and your USB drive, and nothing else.
Go by **size**, because names can be changed. **If anything else is listed, stop
and remove it.**

### 3. Reserve a serial

Take the next unused number from your ledger and add it as `PENDING`.

### 4. Fill in the tool

Open the tool as administrator. Click **Scan Device** if the drive isn't
listed, then enter the [settings above](#-tool-settings).

### 5. Check everything once more

🛑 **Stop here for a second.** Nothing has been written yet, and this is the last
point where you can back out.

- [ ] Every drive listed is one you want to erase, and the sizes are right.
- [ ] Windows is running from the USB drive.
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

Follow [Verify the result](#-verify-the-result), then click **3. Check profile**
in [SSD Identifiers](#-ssd-identifiers) and fix anything marked `FAIL`. Once it
says `PROFILE OK`, change
`PENDING` to `LIVE`, and mark the drive's previous serial `REPLACED`.

The drive is blank now. Create a partition in **Disk Management** before you
use it.

> [!TIP]
> **Flash failed?** Mark that serial `FAILED` and start again from step 3 with
> the next number.

## 🔎 SSD Identifiers

A small tool that shows whether your serials really changed.

![SSD Identifiers comparing saved serials with the current ones](images/ssd-identifiers.png)

*For this picture, the "before" serials were filled in from earlier readings of
the same drives.*

**[⬇️ Download SSD-Identifiers.cmd](https://github.com/Looney3/Looneys-SSD-Spoof/releases/download/ssd-identifiers-v2/SSD-Identifiers.cmd)**
and double-click it. It doesn't need admin or an install.

1. **Before you flash:** click **1. Save BEFORE**. A file named
   `SSD-before-<date>.txt` appears in Downloads.
2. **Flash,** then shut down and start the PC again.
3. **Open it again.** It compares the drives with your newest file by itself. You
   can also click **2. Compare NOW**.
4. **Click 3. Check profile.** Every line should say `PASS`.

| You see | It means |
|---|---|
| 🟢 `CHANGED` | The old and new values are shown side by side |
| ⚪ `same` | That value didn't change |
| 🟠 `SERIAL NOT CHANGED` | The flash didn't take, or the drive needs a full power-off |
| 🟠 `NOT FOUND NOW` | The drive is disconnected, or two drives of the same size moved slots and it won't guess which is which |
| 🟠 `DUPLICATE` | Two drives have the same serial. Reflash one. |

### What Check profile looks for

| Check | If it fails |
|---|---|
| Serial is 20 digits | Set Length to `20` and enter Begin again |
| No other connected drive has the same serial | Reflash one with the next serial |
| Windows sees the same serial as the drive | Shut down fully, cut power for a few seconds and start again |
| The model name matches the real size | Put the real size in the name, such as `512GB` or `1TB` |
| Model and firmware strings are set | Tick those boxes in MP2 and enter values |
| Vendor IDs are `126F` | Fix PCI-VID, PCI-SVID, NVMe-VID or NVMe-SVID |
| Device IDs are `2263` | Fix PCI-DID or PCI-SSID |
| The serial is in your ledger | Checked if `Documents\SSD Spoof\serial-ledger.csv` exists |

Each failure tells you what to change. After fixing one, flash again with the next
serial.

**It only reads.** It never writes to a drive, and it hides the drive Windows is
running from. It's a plain text file, so you can open it in Notepad and check.

> [!NOTE]
> The saved files contain your real serials and disk IDs. Don't post them.

## ✅ Verify the result

### On Windows

Open [SSD Identifiers](#-ssd-identifiers) again. It finds the file you saved and
compares it with your drives automatically. **CHANGED** next to **Serial (SN)**
means the flash worked.

**Serial (SN)** is the one that matters. It comes straight from the controller.
**Serial in Windows** can stay the same, and that doesn't mean the flash failed:
[here's why](#why-windows-may-show-a-different-serial).

Prefer the command line? This prints the current values:

```powershell
powershell -ExecutionPolicy Bypass -File .\read-identity.ps1
```

### On Linux

With `nvme-cli` installed, replace `X` with the drive number:

```sh
sudo nvme id-ctrl /dev/nvmeXn1
```

### What to check

- The serial (`sn`) is exactly the one you reserved.
- The model (`mn`) and firmware (`fr`) match what you entered.
- `vid` and `ssvid` are both `126f`.

## 📸 Example: before and after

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

## 🧠 How it works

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

## 🚧 Limitations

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

## ⏪ Revert to the factory identity

Flash the drive again with the factory model, serial and firmware string you
recorded. Set **Length** to match the factory serial, which may not be 20
characters. If the drive shipped without an OUI or NGUID, there is nothing to
restore for those.

## 🩹 Troubleshooting

| Problem | Likely cause | What to do |
|---|---|---|
| Drive isn't listed | It isn't in ISP mode, or it's in a USB adapter | Fit it in an M.2 NVMe slot and scan again |
| Spare is 0% with a critical warning | Clear SMART was on | Reboot and check again |
| Two drives have the same serial | Begin wasn't changed between flashes | Reflash one with the next unused serial |
| SSVID reads `2263` | NVMe-SVID was set to the device ID | Set it to `126F` and reflash |
| Flash fails at 0% | The firmware package doesn't match the NAND | Use a package that supports the drive's NAND |

## 💬 Common questions

**Is the change permanent?**
Yes, until the drive is flashed again. Formatting it or reinstalling Windows
doesn't bring the old serial back.

**Does it only work on Windows?**
No. Only the flash tool needs Windows. Flash the drive once, and any system you
use it in sees the new serial. You can check it on Linux with `nvme id-ctrl`.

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

## 🆘 Compatible drive, but MP2 doesn't work?

> [!NOTE]
> **Read this only if you already have an SM2263XT drive and the easy tool (MP2)
> won't flash it.** If MP2 works for you, you're done. Go enjoy your drive.

The fallback is **MPTool**, the full production tool. There isn't one MPTool
for every drive. There are dozens of packages, each built for particular flash
chips (NAND), and you need the one that matches yours.

```mermaid
flowchart TD
    A{Does MP2 list<br>and flash the drive?} -->|Yes| B[Use MP2.<br>Stop here.]
    A -->|No| C{Is the controller<br>an SM2263XT?}
    C -->|No| D[These tools are not<br>for your drive.]
    C -->|Yes| E[Find the NAND type]
    E --> F{Is there a package<br>for that NAND?}
    F -->|Yes| G[Use that MPTool package]
    F -->|No| H[Stop. Don't try<br>a package for other chips.]
```

### MP2 or MPTool?

| | MP2 (the easy tool) | MPTool (the fallback) |
|---|---|---|
| **Use it for** | Changing the identity | Drives MP2 can't flash |
| **Replaces the firmware** | Not its purpose | Yes |
| **Must match the NAND** | Worked on both example drives, which have different NAND | **Always** |
| **If you pick the wrong one** | The flash usually just fails | The drive can become unusable |
| **Erases the drive** | Yes | Yes |

### Step 1: Find your NAND type

**The brand and model of the SSD aren't enough.** The same model is often sold
with different chips. Use one of these instead:

- **EasyTools (Windows).** MPTool packages include it as
  `EzTool\EasyTools_2263.exe`. It reads information from the drive. Look for the
  flash type or Flash ID.
- **[ssd-flash-id](https://docs.rs/crate/ssd-flash-id/0.2.2) (Linux).** An
  open-source tool that reads the Flash ID and names the chips. It supports the
  SM2263 family.
- **The chips themselves.** Read the part number printed on the large memory
  chips and look it up. Removing a label can void the warranty.

A Flash ID is a short row of codes, such as `89,A4,08,32,A1,00`. The first code
is the chip maker:

![What the first code of a Flash ID means](images/flash-id-makers.png)

### Step 2: Match the NAND to a package

The last column is the newest version listed on usbdev.ru in December 2026.

| Your NAND | Chip maker | Package name contains | Newest listed |
|---|---|---|---|
| B16 | Micron / Intel | `B16_B17` or `B16B17` | V0429A |
| B17 | Micron / Intel | `B16_B17` or `B16B17` | V0429A |
| B27A, B27B | Micron / Intel | `B27A_B27B` | V0527A |
| B37R | Micron | `B37R` | U1222A |
| B47R | Micron | `B47R` | U0914A |
| B47R_T | Micron | `Micron_B47R_T` | X0304 |
| N28 | Micron / Intel | `N28` | U0324A |
| **N38A** | Intel | `N38A` | **V0701** (listed [below](#example-package-intel-n38a)) |
| N48R | Micron | `N48R` | W0907 |
| BiCS3 | SanDisk | `SndkBics3` or `SNKBiCS3` | T0902A |
| BiCS4 | SanDisk | `SndkBics4` | V0209 |
| BiCS5 | WD / SanDisk | `WD_BiCS5` | V0621 |
| BiCS3 | Toshiba | `TSBBiCS3` | T0709C |
| BiCS4 | Toshiba | `TSBBiCS4` | U1026A |
| V4 | Samsung | `SSV4` | U0422A |
| V5 | Samsung | `SSV5` | U0714A |
| V6 | Samsung | `SSV6` | U0512A |
| 3D V6 | SK hynix | `Hynix_3DV6` | V0225 |
| 3D V7 | SK hynix | `Hynix_3DV7` | W0317 |
| TAS | YMTC | `YMTC_TAS` | V0217A |
| JGS | YMTC | `YMTC_JGS` | U1014A |

Before you download one:

- **Match the chip maker as well as the type.** Toshiba BiCS4 and SanDisk BiCS4
  have separate packages. No package here is labeled for Toshiba BiCS5, so don't
  assume the WD one will work.
- **`256Gb` and `512Gb` in a file name aren't the size of the SSD.** They're the
  size of one piece of memory inside a chip, in giga*bits*.
- **Newest isn't always best.** An older package for your chips beats a newer
  one for different chips.

### Step 3: Download the package

| Site | What's there |
|---|---|
| [usbdev.ru: SM2263XT MPTool](https://www.usbdev.ru/files/smi/sm2263xtmptool/) | Downloads grouped by NAND type (page is mostly in Russian) |
| [NandHub: SM2263XT](https://nandhub.com/zh/MPTool/SMI/SM2263XT/) | Can be filtered by NAND, and shows Flash IDs (in Chinese) |

The file name tells you what you're getting:

![How to read an MPTool package name](images/package-name.png)

> [!CAUTION]
> These are third-party sites, not official Silicon Motion downloads. Scan
> everything before you run it.

### Step 4: Use MPTool

Button names vary a little between versions, but the process is the same.

1. Follow the [safety rules](#-safety-rules): back up, shut down, and leave only
   the target drive and your Windows drive connected.
2. Extract the package to a short path with no spaces, such as `C:\SMI`. Long
   paths can cause file-copy errors.
3. Run the `.exe` as administrator and scan for drives. Confirm that only the
   target is listed.
4. Open the **Parameter** tab and unlock the config.

   > **🔑 The password is two spaces.** Press the spacebar twice, then click
   > **OK**. The box may look empty, which is normal.

5. Check that the flash type shown matches your NAND. **If it doesn't, stop.
   You have the wrong package.**
6. Set the model, serial and firmware string. Use a serial from your
   [ledger](#keep-a-ledger). If you don't know what another setting does, leave
   it alone.
7. Save the config, go back to the main tab and start. Don't cut power, even if
   it seems slow: this can take much longer than MP2.
8. When it reports a pass, shut down, start again and
   [verify the result](#-verify-the-result).

### Example package: Intel N38A

This is the MPTool package used by this guide's author.

| | |
|---|---|
| **Package** | `SM2263XT_Intel_N38A_PKGV0701_FWV0628A0` |
| **Version** | V0701B |
| **File** | `SM2263XT_MPTool.exe`, 6,168,064 bytes |
| **Supported NAND** | **Intel N38A only** |
| **Digital signature** | None |
| **SHA-256** | `AC484188BFFE6E7BF173BDDDD472FF54D583EDA252AF9EA34BBD63E2E9F644E7` |

And here's how the two example drives compare:

| Drive | NAND | MP2 | This N38A package |
|---|---|---|---|
| 1 TB | Intel N38A | ✅ Works | Matches the NAND |
| 512 GB | Toshiba BiCS5 | ✅ Works | ❌ Don't use it |

The size isn't what matters. A different 1 TB drive could have other chips and
need another package.

### If MPTool doesn't work

| Problem | What to try |
|---|---|
| The drive isn't listed | Use an M.2 NVMe slot, not a USB adapter. Shut down fully and scan again. |
| It says the flash isn't supported | The package doesn't match your NAND. Go back to step 1. |
| "Can't copy file" error | Move the tool to a short path with no spaces, and check that your antivirus hasn't removed any files. |
| It fails partway through | Don't switch to a random package. Confirm the Flash ID, then try another version for the **same** NAND. |

## 🏆 Drive tiers

*Controllers checked against published specs and reviews in December 2026.*

> [!IMPORTANT]
> **MP2, the tool in this guide, only works on the SM2263XT.** Brands change controllers without changing the
> model name, so [check the PCI ID](#find-the-pci-id) of the drive in your hand. This list can't promise that
> a drive will flash: apart from the two example drives in this guide, these haven't been flashed for it.
> Changing the serial **erases the drive**, whichever tool you use.

### Tier A: SM2263XT, this guide applies

| Drive | Controller | Rating | Serial can be changed? | Notes |
|---|---|---|---|---|
| Mushkin Helix-L `MKNSSDHL1TB-D8` | SM2263XT | A | ✅ Yes, with MP2 | Less common |
| Kingston NV1 `SNVS/1000G` | SM2263XT or Phison E13T | A | ✅ With MP2, if it's the SM2263XT version | Common. The controller varies between units. |
| Patriot P300 `P300P1TBM28` | SM2263XT or Phison E13T | A− | ✅ With MP2, if it's the SM2263XT version | Black board: SM2263XT. Blue board (US): Phison. Both use the same part number. |
| Silicon Power P34A60 | SM2263XT | B | ✅ Yes, with MP2 | Some 512 GB units use the SM2263EN, which needs its own firmware package |
| Netac N930E Pro | SM2263XT | B | ✅ Yes, with MP2 | The Pro only. The controller of the plain N930E isn't confirmed. |
| Asgard AN2 | SM2263XT | B | ✅ Yes, with MP2 | The AN3 is a different controller, see Tier B |
| HP EX900 | SM2263XT | B− | ✅ Yes, with MP2 | Old, low stock |
| KingSpec NE series | SM2263XT reported, varies | B− | ✅ With MP2, if it's the SM2263XT version | Only one source names the controller. Check the PCI ID. |

### Tier B: possible, but not with this guide's MP2

These need a different tool made for their controller, [listed below](#read-and-write-tools-for-drives-that-dont-use-mp2).
None of them were tested for this guide.

| Drive | Controller | Rating | Serial can be changed? | Notes |
|---|---|---|---|---|
| Fanxiang S500 Pro | Maxio MAP1202 | B | 🟡 With a MAP1202 tool | Reported working by [another project](https://github.com/dom0ng/map1202) |
| Asgard AN3 | Maxio MAP1202 | B− | 🟡 With a MAP1202 tool | Same controller, not confirmed on this drive |
| Netac NV3000 | Maxio MAP1202 or Realtek RTS5766DL | B− | 🟡 Depends on the version | Check the controller first |
| HP EX950 | SM2262EN | B | 🟡 With the SM2262EN's own MP2 or MPTool | Has DRAM. The package must match the NAND. |
| Mushkin Pilot-E | SM2262EN | B | 🟡 With the SM2262EN's own MP2 or MPTool | Same controller, scarcer |
| ADATA SX8200 Pro | SM2262EN or SM2262G | C | 🟡 With a matching MPTool | Controller and NAND changed several times |
| ADATA Swordfish / XPG SX6000 Lite | Realtek RTS5763DL | C+ | 🟡 With Realtek's tools | Not confirmed on these drives |
| Silicon Power P34A80 | Phison E12 or Realtek RTS5762 | C+ | 🟡 Realtek version only | No serial tool found for the Phison version |
| Fanxiang S690Q | Realtek RTS5772DL (RL6817) | C | 🟡 Not confirmed | Tools for this controller exist, but no report of a serial change was found |
| KingFast / Kootion / Kingdata / Movespeed | Varies | C | 🟡 Depends on the controller | No fixed controller. One Movespeed 1 TB model uses the Maxio MAP1602. |

### Tier C: skip these

| Drive | Controller | Rating | Serial can be changed? | Notes |
|---|---|---|---|---|
| Crucial P2 `CT1000P2SSD8` | Phison E13T | Skip | ❌ No tool found | Not an SM2263XT |
| WD SN520 | WD's own controller | Skip | ❌ No tool found | Not an SM2263XT |
| Netac NV5000 | Phison E16 or TenaFe TC2200 | Skip | ❌ No tool found | Not Maxio. The NV5000-T is a separate model. |
| Any other Phison E13T / E15T drive | Phison | Skip | ❌ No tool found | The E13T reset tool wipes a drive. It isn't a serial editor. |

### Read and write tools for drives that don't use MP2

- **Read** tools show the controller and memory chips. Run one first. It tells you which write tool you need.
- **Write** tools can change the serial and model, or are the factory tools for that controller.

| Drive | Controller | Read with | Write with |
|---|---|---|---|
| Fanxiang S500 Pro | MAP1202 | [maxio_nvme_fid](https://www.usbdev.ru/files/maxio/maxionvmefid/) | [map1202](https://github.com/dom0ng/map1202), or a [MAP1202 MPTool](https://nandhub.com/en/MPTool/Maxio/MAP1202/) |
| Asgard AN3 | MAP1202 | [maxio_nvme_fid](https://www.usbdev.ru/files/maxio/maxionvmefid/) | [map1202](https://github.com/dom0ng/map1202), or a [MAP1202 MPTool](https://nandhub.com/en/MPTool/Maxio/MAP1202/) |
| Netac NV3000 | MAP1202 | [maxio_nvme_fid](https://www.usbdev.ru/files/maxio/maxionvmefid/) | [map1202](https://github.com/dom0ng/map1202), or a [MAP1202 MPTool](https://nandhub.com/en/MPTool/Maxio/MAP1202/) |
| Netac NV3000 | RTS5766DL | [rtl_nvme_flash_id](https://www.usbdev.ru/files/realtek/rtlnvmeflashid/) | SSDMP for the RTS5766DL (see [this thread](https://www.usbdev.ru/f/index.php?topic=12584.0)) |
| HP EX950 | SM2262EN | [smi_nvme_flash_id](https://www.usbdev.ru/files/smi/sminvmeflashid/) | SM2262EN MP2 (listed on [this page](https://www.usbdev.ru/files/smi/)), or the [SM2262EN MPTool](https://www.usbdev.ru/files/smi/sm2262enmptool/) |
| Mushkin Pilot-E | SM2262EN | [smi_nvme_flash_id](https://www.usbdev.ru/files/smi/sminvmeflashid/) | SM2262EN MP2 (listed on [this page](https://www.usbdev.ru/files/smi/)), or the [SM2262EN MPTool](https://www.usbdev.ru/files/smi/sm2262enmptool/) |
| ADATA SX8200 Pro | SM2262EN | [smi_nvme_flash_id](https://www.usbdev.ru/files/smi/sminvmeflashid/) | SM2262EN MP2 (listed on [this page](https://www.usbdev.ru/files/smi/)), or the [SM2262EN MPTool](https://www.usbdev.ru/files/smi/sm2262enmptool/) |
| ADATA SX8200 Pro | SM2262G | [smi_nvme_flash_id](https://www.usbdev.ru/files/smi/sminvmeflashid/) | Not confirmed. Don't assume the SM2262EN tools fit. |
| ADATA Swordfish / XPG SX6000 Lite | RTS5763DL | [rtl_nvme_flash_id](https://www.usbdev.ru/files/realtek/rtlnvmeflashid/) | [Realtek SSDtoolkits](https://www.usbdev.ru/files/realtek/realtekssdtoolkits/), or the [RTS5763DL MPTool](https://www.usbdev.ru/files/realtek/rts5763dlssdmp/) |
| Silicon Power P34A80 | RTS5762 | [rtl_nvme_flash_id](https://www.usbdev.ru/files/realtek/rtlnvmeflashid/) | [Realtek SSDtoolkits](https://www.usbdev.ru/files/realtek/realtekssdtoolkits/) |
| Silicon Power P34A80 | Phison E12 | [phison_nvme_flash_id2](https://www.usbdev.ru/files/phison/phisonnvmeflashid2/) | ❌ None found |
| Fanxiang S690Q | RTS5772DL | [ssd-flash-id](https://github.com/pseudolabel/ssd-flash-id) (Linux) | An MPTool exists, but no open download was found |
| Movespeed 1 TB | MAP1602 | [maxio_nvme_fid](https://www.usbdev.ru/files/maxio/maxionvmefid/) | [MAP1602 MPTool](https://www.usbdev.ru/files/maxio/map1602mptool/) |
| KingFast / Kootion / Kingdata | Varies, not confirmed | Check the PCI ID first | [YS9205 MPTool](https://www.usbdev.ru/files/silicongo/), only if it's a YS9205 |
| Crucial P2 | Phison E13T | [phison_nvme_flash_id2](https://www.usbdev.ru/files/phison/phisonnvmeflashid2/) | ❌ None found |
| Kingston NV1 / Patriot P300, Phison versions | Phison E13T | [phison_nvme_flash_id2](https://www.usbdev.ru/files/phison/phisonnvmeflashid2/) | ❌ None found |
| Other Phison E15T drives | Phison E15T | [phison_e7_flash_id](https://www.usbdev.ru/files/phison/phisone7flashid/) | ❌ None found |
| Netac NV5000 | Phison E16 | [phison_nvme_flash_id2](https://www.usbdev.ru/files/phison/phisonnvmeflashid2/) | ❌ None found |
| Netac NV5000 | TenaFe TC2200 | [tenafe_nvme_flash_id](https://www.usbdev.ru/files/tenafe/tenafenvmeflashid/). Doesn't work on every firmware. | ❌ None found |
| WD SN520 | WD's own | Only the basics, with [`nvme id-ctrl`](#on-linux) | ❌ None found |

On Linux, [ssd-flash-id](https://github.com/pseudolabel/ssd-flash-id) reads the Silicon Motion, Maxio, Realtek and TenaFe controllers above, and the
Phison E12 and E16.

> [!CAUTION]
> **None of these were tested for this guide.** Back up first and expect the drive to be **erased**.
> - An MPTool must match the drive's **memory chips** as well as its controller. The wrong one can kill the drive.
> - Some need their own driver, a USB adapter, or two contacts on the board bridged.
> - These are third-party downloads, not official ones, and most pages are in Russian. Scan everything and use your
>   separate spoofing Windows.
> - The `map1202` tool only accepts serials up to 13 characters, so this guide's 20-digit serials won't fit.

---

<p align="center"><b>Back up first. Check the drive twice. Flash once.</b></p>
