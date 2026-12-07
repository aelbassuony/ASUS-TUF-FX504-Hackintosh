<p align="center"><img src="assets/banner.png" alt="ASUS TUF FX504 Hackintosh, macOS Tahoe 26, OpenCore 1.0.8" width="100%"></p>

<p align="center"><img src="assets/about-this-mac.jpg" alt="About This Mac showing the Hackintosh laptop's hardware and macOS version" width="70%"></p>

# ASUS TUF FX504 Hackintosh — OpenCore EFI for macOS Tahoe 26

OpenCore **1.0.8** EFI for the **ASUS TUF Gaming FX504** laptop, running **macOS Tahoe 26.7**, the last macOS release for Intel Macs.

| | |
|---|---|
| **Tested on** | FX504**GE**, i7-8750H, Intel UHD 630, GTX 1050 Ti (switched off), Intel Wireless-AC 9560 |
| **Should also work** | FX504**GD** (GTX 1050), FX504**GM** (GTX 1060), i5-8300H versions, and the same laptop sold as **FX80 / FX86**. Not tested. Reports welcome |
| **Will not work** | FX505 (AMD), FX705 (17-inch, different board) |
| **macOS** | Tahoe 26.7.3 (25G342) |
| **SMBIOS** | MacBookPro16,1 |
| **OpenCore** | 1.0.8 RELEASE (`OpenCore.efi` is byte-identical to the official release) |

## What works

- ✅ Intel UHD 630 graphics, full acceleration, 1080p at 120 Hz
- ✅ Screen brightness and brightness keys. The backlight comes on by itself at boot (see notes)
- ✅ Wi-Fi, Intel AC 9560 (AirportItlwm Tahoe build, so it joins networks from the normal Wi-Fi menu)
- ✅ Bluetooth, Intel 9560. Comes back after sleep with the optional [wake fix](post-install/wake-fix)
- ✅ Speakers and internal microphone (ALC255, layout 30)
- ✅ Keyboard and trackpad with gestures (I2C)
- ✅ Gigabit Ethernet (Realtek RTL8111)
- ✅ Battery percentage
- ✅ Sleep and wake
- ✅ Webcam. Comes back after sleep with the optional [wake fix](post-install/wake-fix)
- ✅ SSD TRIM
- ✅ NVIDIA GPU switched off completely, so it doesn't drain the battery or heat the laptop

## What doesn't work

- ❌ NVIDIA GTX 1050 / 1050 Ti / 1060. macOS has no driver for these cards (any laptop, any EFI). It is powered off instead
- ❌ AirDrop, Handoff and other Continuity features that need Apple's own Wi-Fi card
- ❌ Wi-Fi networks that are WPA3-only, or mixed WPA/WPA2 (an Intel Wi-Fi driver limit)
- ⚠️ Wi-Fi takes about 15 s to reconnect after wake (a real MacBook takes about 3-5 s)

## Not tested yet

- HDMI output
- Headphone jack
- FX504GD / GM / FX80 / FX86, and units with a non-Intel Wi-Fi card

## Before you start

1. **Back up your data.**
2. **Generate your own serial numbers.** The serial number, board serial (MLB), UUID and ROM in `config.plist` are placeholders. Use [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) or `macserial`, model `MacBookPro16,1`, and fill in `PlatformInfo → Generic`. Check the serial is *not* valid on Apple's coverage site.
3. **BIOS settings:** Secure Boot **off**, Fast Boot **off**, CSM **off**, SATA mode **AHCI**.
4. **SSD:** Samsung PM981 and Intel 600p drives don't work with macOS. Most other NVMe and SATA SSDs are fine.
5. **Install over Ethernet** if you can. The Wi-Fi driver is less reliable inside the installer.

## Install, in short

1. Make a macOS Tahoe recovery USB ([Dortania guide](https://dortania.github.io/OpenCore-Install-Guide/installer-guide/)). On Windows: `macrecovery.py`, a FAT32 USB stick.
2. Download `EFI-FX504-Tahoe.zip` from [Releases](../../releases/latest) (or clone this repo) and copy the `EFI` folder to the root of the USB stick.
3. Boot the stick (Esc on the ASUS logo), install macOS onto an APFS / GUID drive.
4. When macOS boots, copy the `EFI` folder to the internal drive's EFI partition so the laptop boots without the stick.
5. Optional: install the [wake fix](post-install/wake-fix) for Bluetooth and the webcam after sleep.

## Notes

- **Black screen at boot on Tahoe:** WhateverGreen's newer backlight fix (`enable-backlight-registers-alternative-fix`) silently fails on macOS 26.7, because Apple changed the graphics driver back to an older layout ([acidanthera/bugtracker#2560](https://github.com/acidanthera/bugtracker/issues/2560)). This EFI uses the original fix (`enable-backlight-registers-fix`) instead, and the screen comes on by itself.
- **Bluetooth and webcam after sleep:** on Tahoe, the Intel Bluetooth chip loses its firmware in sleep, and the webcam stops answering. The small helper in [`post-install/wake-fix`](post-install/wake-fix) resets both USB devices right after wake. Bluetooth is back in about 8 s.
- **NVIDIA off:** `SSDT-dGPU-Off.aml` powers the dGPU down at boot instead of just hiding it.
- Boot picker: built-in text picker, 3 s timeout. `SecureBootModel` is `Disabled`.

## What's inside

| Part | Version |
|---|---|
| OpenCore | 1.0.8 |
| Lilu | 1.7.2 |
| VirtualSMC + SMCBatteryManager, SMCProcessor, SMCSuperIO | 1.3.8 |
| WhateverGreen | 1.7.1 |
| AppleALC | 1.9.8 |
| SimpleHDA | 1.0.1 |
| AirportItlwm (Tahoe build) | 2.4.0 |
| IntelBluetoothFirmware + IntelBTPatcher (Tahoe builds) | 2.5.3 |
| BlueToolFixup | 2.7.2 |
| VoodooI2C + VoodooI2CHID | 2.9.1 / 1.0 |
| VoodooPS2Controller | 2.3.7 |
| BrightnessKeys | 1.0.3 |
| RealtekRTL8111 | 3.0.0 |
| APFSPayloadFixup | 1.0.0 |

ACPI: SSDT-EC, SSDT-PLUG, SSDT-PMC, SSDT-PNLF, SSDT-USBX, SSDT-USBMap, SSDT-XOSI, SSDT-dGPU-Off.

## Credits

- Started from [RobyRew's FX504GE OpenCore EFI](https://github.com/RobyRew/ASUS-FX504GE-Hackintosh_OpenCore), then updated to OpenCore 1.0.8, Tahoe drivers and a new SMBIOS
- [Acidanthera](https://github.com/acidanthera): OpenCore, Lilu, VirtualSMC, WhateverGreen, AppleALC, BrightnessKeys, BlueToolFixup
- [OpenIntelWireless](https://github.com/OpenIntelWireless) and [laobamac](https://github.com/laobamac): Intel Wi-Fi and Bluetooth drivers (Tahoe builds), SimpleHDA
- [VoodooI2C](https://github.com/VoodooI2C/VoodooI2C), [Mieze](https://github.com/Mieze) (RealtekRTL8111), [lvs1974](https://github.com/lvs1974) (APFSPayloadFixup)
- [Dortania](https://dortania.github.io): guides and prebuilt SSDTs

Each driver keeps its own licence. My own files (config, README, wake fix) are MIT.

## Disclaimer

For learning and personal use. macOS is licensed by Apple for Apple hardware. You're responsible for your own machine and data.
