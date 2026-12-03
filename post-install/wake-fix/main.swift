// wake-fix: re-enumerates the Intel Bluetooth chip and the webcam after sleep on macOS Tahoe (ASUS FX504GE)
// Event-driven: no polling while idle.
// Waits for macOS's own "system has powered on" event (no polling, no CPU
// while idle). On every wake: give USB ~2 s to settle, USB-reset the Intel
// Bluetooth chip (8087:0aaa) so it re-enumerates and IntelBluetoothFirmware
// reloads its firmware, then verify; retry up to 3 times.
// The chip loses its firmware on every sleep on this laptop, and bluetoothd
// only notices ~20-30 s after wake; resetting straight away avoids that wait.
import Foundation
import IOKit
import IOKit.pwr_mgt
import IOUSBHost

let logPath = "/var/log/fx504-wake-fix.log"
func log(_ s: String) {
    let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd HH:mm:ss"
    let line = "\(f.string(from: Date())) \(s)\n"
    if let h = FileHandle(forWritingAtPath: logPath) {
        h.seekToEndOfFile(); h.write(line.data(using: .utf8)!); h.closeFile()
    } else {
        FileManager.default.createFile(atPath: logPath, contents: line.data(using: .utf8))
    }
}

func btBroken() -> Bool {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
    p.arguments = ["SPBluetoothDataType"]
    let pipe = Pipe(); p.standardOutput = pipe; p.standardError = FileHandle.nullDevice
    do { try p.run() } catch { return false }
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    p.waitUntilExit()
    let out = String(data: data, encoding: .utf8) ?? ""
    return out.contains("Chipset: BCM_4350C2") || out.contains("Address: NULL")
}

func usbService(_ vid: Int, _ pid: Int) -> io_service_t {
    let match = IOServiceMatching("IOUSBHostDevice") as NSMutableDictionary
    match["idVendor"] = vid
    match["idProduct"] = pid
    return IOServiceGetMatchingService(kIOMainPortDefault, match as CFDictionary)
}

func resetUSB(_ vid: Int, _ pid: Int) -> String {
    let svc = usbService(vid, pid)
    if svc == 0 { return "no-device" }
    defer { IOObjectRelease(svc) }
    do {
        let dev = try IOUSBHostDevice(__ioService: svc, options: [.deviceCapture], queue: nil, interestHandler: nil)
        defer { dev.destroy() }
        try dev.reset()
        return "reset-ok"
    } catch {
        return "reset-failed: \(error.localizedDescription)"
    }
}

func resetChip() -> String { resetUSB(0x8087, 0x0aaa) }

// Webcam (13d3:5666) also loses its state in sleep: control requests fail
// with 0xe00002ed until it is USB-reset. Probe = UVC GET_CUR VS_PROBE_CONTROL.
func cameraOK() -> Bool {
    let svc = usbService(0x13d3, 0x5666)
    if svc == 0 { return true }   // camera absent: nothing to do
    defer { IOObjectRelease(svc) }
    do {
        let d = try IOUSBHostDevice(__ioService: svc, options: [], queue: nil, interestHandler: nil)
        defer { d.destroy() }
        let req = IOUSBDeviceRequest(bmRequestType: 0xA1, bRequest: 0x81, wValue: 0x0100, wIndex: 1, wLength: 26)
        let buf = NSMutableData(length: 26)!
        var n = 0
        try d.__send(req, data: buf, bytesTransferred: &n, completionTimeout: 1.0)
        return true
    } catch { return false }
}

func fixCamera() {
    for attempt in 1...3 {
        log("camera reset attempt \(attempt): \(resetUSB(0x13d3, 0x5666))")
        Thread.sleep(forTimeInterval: 3)
        if cameraOK() { log("camera back"); return }
    }
    log("camera still broken after 3 resets")
}

let camQueue = DispatchQueue(label: "cam-wake-fix")
var busy = false
let work = DispatchQueue(label: "bt-wake-fix")

func handleWake() {
    work.async {
        if busy { return }
        busy = true
        defer { busy = false }
        log("wake")
        Thread.sleep(forTimeInterval: 2)
        camQueue.async { fixCamera() }
        for attempt in 1...3 {
            log("reset attempt \(attempt): \(resetChip())")
            // firmware upload + bluetoothd re-init normally takes ~10-12 s
            var ok = false
            for _ in 0..<20 {
                Thread.sleep(forTimeInterval: 1)
                if !btBroken() { ok = true; break }
            }
            // bluetoothd can report OK briefly before the transport fails; confirm
            if ok {
                Thread.sleep(forTimeInterval: 3)
                if !btBroken() { log("Bluetooth back"); return }
            }
        }
        log("still broken after 3 resets")
    }
}

// --- power notifications -------------------------------------------------
var rootPort: io_connect_t = 0
var notifier: io_object_t = 0
var notifyPort: IONotificationPortRef?

let msgCanSystemSleep: UInt32 = 0xE0000270
let msgSystemWillSleep: UInt32 = 0xE0000280
let msgSystemHasPoweredOn: UInt32 = 0xE0000300

let callback: IOServiceInterestCallback = { _, _, messageType, messageArgument in
    switch messageType {
    case msgCanSystemSleep, msgSystemWillSleep:
        IOAllowPowerChange(rootPort, Int(bitPattern: messageArgument))
    case msgSystemHasPoweredOn:
        handleWake()
    default:
        break
    }
}

if CommandLine.arguments.contains("--test-camera") {
    print("camera OK before:", cameraOK()); fixCamera(); print("camera OK after:", cameraOK()); exit(0)
}

rootPort = IORegisterForSystemPower(nil, &notifyPort, callback, &notifier)
if rootPort == 0 { log("IORegisterForSystemPower failed"); exit(1) }
CFRunLoopAddSource(CFRunLoopGetCurrent(),
                   IONotificationPortGetRunLoopSource(notifyPort).takeUnretainedValue(),
                   .defaultMode)
log("started (event-driven)")
CFRunLoopRun()
