# Wake fix: Bluetooth and webcam after sleep (macOS Tahoe)

On macOS Tahoe the FX504's Intel Bluetooth chip (USB `8087:0aaa`) loses its firmware during sleep, and the webcam (USB `13d3:5666`) stops answering. Unplugging and replugging them would fix it, but both are inside the laptop.

This small helper does the same in software. It waits for macOS's own wake event (no polling, no CPU use while idle), then resets those two USB devices so their drivers load again. Bluetooth is back about 8 seconds after you open the lid. It retries up to 3 times and logs to `/var/log/fx504-wake-fix.log`.

Different webcam or Bluetooth chip? Check the IDs with `system_profiler SPUSBDataType` and edit them in `main.swift`.

## Install (needs Xcode Command Line Tools: `xcode-select --install`)

```sh
swiftc -O main.swift -o fx504-wake-fix -framework IOKit -framework IOUSBHost
sudo install -m 755 fx504-wake-fix /usr/local/sbin/fx504-wake-fix
sudo install -m 644 com.fx504.wake-fix.plist /Library/LaunchDaemons/
sudo launchctl load -w /Library/LaunchDaemons/com.fx504.wake-fix.plist
```

## Remove

```sh
sudo launchctl unload -w /Library/LaunchDaemons/com.fx504.wake-fix.plist
sudo rm /Library/LaunchDaemons/com.fx504.wake-fix.plist /usr/local/sbin/fx504-wake-fix
```
