# live-signal

A macOS command-line tool that displays **live WiFi signal strength** in real-time, with a colored progress bar, sparkline history graph, and detailed connection info.

![screenshot](screenshot.png)

## Features

- **Live RSSI monitoring** — updates every second
- **Colored signal bar** — green / yellow / red based on quality
- **SNR (Signal-to-Noise Ratio)** calculation and display
- **Sparkline history graph** — last 50 readings, color-coded by quality
- **Min / Max / Avg statistics** over the history window
- **Connection details** — channel, band, width, TX rate, security type
- **No sudo required** — uses Apple's CoreWLAN framework directly
- **Clean TUI** — boxed layout with ANSI colors and Unicode graphics

## Requirements

- macOS 13+ (Ventura or later)
- Swift 5.9+ (Xcode Command Line Tools)

## Installation

### Compile from source

```bash
git clone https://github.com/Sir-Goose/live-signal.git
cd live-signal
swiftc -framework CoreWLAN -o live-signal live-signal.swift
```

### Run

```bash
./live-signal
```

Press `Ctrl+C` to exit.

## How it works

The tool uses Apple's [CoreWLAN](https://developer.apple.com/documentation/corewlan) framework to query the WiFi interface directly — no `sudo` or third-party dependencies required. It polls `CWWiFiClient` every second for:

| Metric | CoreWLAN API | Description |
|--------|-------------|-------------|
| RSSI | `rssiValue()` | Received signal strength in dBm |
| Noise | `noiseMeasurement()` | Background noise floor in dBm |
| TX Rate | `transmitRate()` | Current transmit rate in Mbps |
| Channel | `wlanChannel()` | Channel number, band, and width |
| Security | `security()` | Encryption type (WPA2, WPA3, etc.) |

The SNR is calculated as `RSSI - Noise`.

### Signal quality reference

| RSSI (dBm) | Quality | Color |
|------------|---------|-------|
| -30 to -50 | Excellent | Green |
| -51 to -60 | Good | Green |
| -61 to -70 | Fair | Yellow |
| -71 to -80 | Very Weak | Red |
| -81 or lower | Unusable | Red |

## Privacy note

On macOS 14+ (Sonoma), Apple requires Location Services permission to read the WiFi network name (SSID). The tool will show `Hidden (macOS privacy)` for the SSID and BSSID unless you grant Location Services access to your terminal:

1. Open **System Settings → Privacy & Security → Location Services**
2. Enable **Terminal** (or your terminal app of choice)
3. Restart the tool

Signal strength, noise, channel, TX rate, and all other metrics work without any permissions.

## License

MIT
