import CoreWLAN
import Foundation

// MARK: - ANSI Colors
let RESET  = "\u{1B}[0m"
let BOLD   = "\u{1B}[1m"
let DIM    = "\u{1B}[2m"
let RED    = "\u{1B}[31m"
let GREEN  = "\u{1B}[32m"
let YELLOW = "\u{1B}[33m"
let CYAN   = "\u{1B}[36m"
let GRAY   = "\u{1B}[90m"

// MARK: - Helpers
func visibleLength(_ s: String) -> Int {
    var count = 0
    var inEscape = false
    for ch in s {
        if ch == "\u{1B}" { inEscape = true }
        else if inEscape { if ch == "m" { inEscape = false } }
        else { count += 1 }
    }
    return count
}

let BOX_WIDTH = 64

func boxLine(_ content: String = "") -> String {
    let pad = BOX_WIDTH - 2 - visibleLength(content)
    return "│" + content + String(repeating: " ", count: max(0, pad)) + "│"
}

func separator() -> String {
    "├" + String(repeating: "─", count: BOX_WIDTH - 2) + "┤"
}

func progressBar(pct: Double, width: Int = 20) -> String {
    let filled = Int(pct / 100.0 * Double(width))
    return String(repeating: "█", count: max(0, filled)) +
           String(repeating: "░", count: max(0, width - filled))
}

// MARK: - WiFi Info
struct WiFiInfo {
    let ssid: String
    let rssi: Int
    let noise: Int
    let channelNumber: Int
    let channelBand: String
    let channelWidth: String
    let txRate: Double
    let security: String
    let bssid: String
    let interfaceName: String
}

func fetchWiFiInfo() -> WiFiInfo? {
    guard let iface = CWWiFiClient.shared().interface() else { return nil }

    let rssi = iface.rssiValue()
    let noise = iface.noiseMeasurement()
    let txRate = iface.transmitRate()
    let interfaceName = iface.interfaceName ?? "unknown"
    let ssid = iface.ssid() ?? "Hidden (macOS privacy)"
    let bssid = iface.bssid() ?? "Hidden"

    let ch = iface.wlanChannel()
    let channelNumber = ch?.channelNumber ?? 0

    let channelBand: String
    if channelNumber >= 1 && channelNumber <= 14 { channelBand = "2.4GHz" }
    else if channelNumber >= 36 && channelNumber <= 165 { channelBand = "5GHz" }
    else { channelBand = "Unknown" }

    let channelWidth: String
    switch ch?.channelWidth.rawValue {
    case 1: channelWidth = "20MHz"
    case 2: channelWidth = "40MHz"
    case 3: channelWidth = "80MHz"
    case 4: channelWidth = "160MHz"
    default: channelWidth = "Unknown"
    }

    let security: String
    switch iface.security().rawValue {
    case 0: security = "Open"
    case 1: security = "WEP"
    case 2: security = "WPA Personal"
    case 3: security = "WPA2 Personal"
    case 4: security = "WPA3 Personal"
    case 5: security = "WPA Enterprise"
    case 6: security = "WPA2 Enterprise"
    case 7: security = "WPA3 Enterprise"
    case 8: security = "WPS"
    default: security = "Unknown"
    }

    return WiFiInfo(ssid: ssid, rssi: rssi, noise: noise,
                    channelNumber: channelNumber, channelBand: channelBand,
                    channelWidth: channelWidth, txRate: txRate,
                    security: security, bssid: bssid, interfaceName: interfaceName)
}

// MARK: - Quality
func signalQuality(rssi: Int) -> (pct: Double, label: String, color: String) {
    let pct = max(0, min(100, Double(rssi + 100) * 2.0))
    switch rssi {
    case Int.min ... -81: return (pct, "Unusable", RED)
    case -80 ... -71:     return (pct, "Very Weak", RED)
    case -70 ... -61:     return (pct, "Weak", YELLOW)
    case -60 ... -51:     return (pct, "Fair", YELLOW)
    case -50 ... -31:     return (pct, "Good", GREEN)
    default:              return (100, "Excellent", GREEN)
    }
}

func snrQuality(snr: Int) -> (pct: Double, label: String, color: String) {
    let pct = max(0, min(100, Double(snr) / 40.0 * 100.0))
    switch snr {
    case Int.min ... 9: return (pct, "Unusable", RED)
    case 10 ... 14:     return (pct, "Poor", YELLOW)
    case 15 ... 24:     return (pct, "Fair", YELLOW)
    case 25 ... 40:     return (pct, "Good", GREEN)
    default:            return (100, "Excellent", GREEN)
    }
}

// MARK: - Sparkline
func coloredSparkline(values: [Int]) -> String {
    let blocks = ["▁", "▂", "▃", "▄", "▅", "▆", "▇", "█"]
    let minVal = -90, maxVal = -30, range = maxVal - minVal
    return values.map { v in
        let n = max(0, min(7, Int(Double(v - minVal) / Double(range) * 7.0)))
        let (_, _, color) = signalQuality(rssi: v)
        return color + blocks[n] + RESET
    }.joined()
}

// MARK: - Render
func formatTime(_ date: Date) -> String {
    let f = DateFormatter()
    f.dateFormat = "HH:mm:ss"
    return f.string(from: date)
}

func render(info: WiFiInfo?, history: [Int]) {
    print("\u{1B}[2J\u{1B}[H", terminator: "")

    let top = "┌" + String(repeating: "─", count: BOX_WIDTH - 2) + "┐"
    let bot = "└" + String(repeating: "─", count: BOX_WIDTH - 2) + "┘"
    let mid = separator()
    let timeStr = formatTime(Date())

    print(top)
    print(boxLine("  \(BOLD)WiFi Signal Monitor\(RESET)  \(GREEN)● Live\(RESET)"))
    print(mid)

    if let info = info {
        print(boxLine())
        print(boxLine("  \(CYAN)Network\(RESET)     \(info.ssid)"))
        print(boxLine("  \(CYAN)Interface\(RESET)  \(info.interfaceName)"))
        print(boxLine("  \(CYAN)BSSID\(RESET)      \(info.bssid)"))
        print(boxLine("  \(CYAN)Channel\(RESET)    \(info.channelNumber) (\(info.channelBand), \(info.channelWidth))"))
        print(boxLine("  \(CYAN)TX Rate\(RESET)    \(String(format: "%.1f", info.txRate)) Mbps"))
        print(boxLine("  \(CYAN)Security\(RESET)   \(info.security)"))
        print(boxLine())
        print(mid)

        let (sigPct, sigLabel, sigColor) = signalQuality(rssi: info.rssi)
        let snr = info.rssi - info.noise
        let (snrPct, snrLabel, snrColor) = snrQuality(snr: snr)

        print(boxLine())
        let sigBar = sigColor + progressBar(pct: sigPct) + RESET
        print(boxLine("  \(CYAN)Signal\(RESET)    \(BOLD)\(info.rssi)\(RESET) dBm  \(sigBar)  \(Int(sigPct))%  \(sigColor)\(sigLabel)\(RESET)"))
        print(boxLine("  \(CYAN)Noise\(RESET)     \(info.noise) dBm"))
        let snrBar = snrColor + progressBar(pct: snrPct) + RESET
        print(boxLine("  \(CYAN)SNR\(RESET)       \(BOLD)\(snr)\(RESET) dB   \(snrBar)  \(Int(snrPct))%  \(snrColor)\(snrLabel)\(RESET)"))
        print(boxLine())

        if !history.isEmpty {
            print(mid)
            print(boxLine())
            let spark = coloredSparkline(values: history)
            let pad = max(0, 50 - history.count)
            let padded = String(repeating: " ", count: pad) + spark
            print(boxLine("  " + padded))

            let mn = history.min() ?? 0
            let mx = history.max() ?? 0
            let avg = history.reduce(0, +) / history.count
            let stats = "Min \(mn)  Max \(mx)  Avg \(avg) dBm"
            let statsPad = max(0, 50 - stats.count) / 2
            print(boxLine("  \(GRAY)-90dBm\(RESET)" + String(repeating: " ", count: statsPad) + stats + String(repeating: " ", count: max(0, 50 - 6 - statsPad - stats.count)) + "\(GRAY)-30dBm\(RESET)"))
            print(boxLine())
        }
    } else {
        print(boxLine())
        print(boxLine("  \(RED)⚠  WiFi not available\(RESET)"))
        print(boxLine())
    }

    print(mid)
    let footer = "  \(DIM)Press Ctrl+C to exit\(RESET)"
    let footerPad = BOX_WIDTH - 2 - visibleLength(footer) - visibleLength(timeStr) - 2
    print("│" + footer + String(repeating: " ", count: max(0, footerPad)) + "\(GRAY)\(timeStr)\(RESET) │")
    print(bot)
}

// MARK: - Main
var history: [Int] = []
let maxHistory = 50

signal(SIGINT) { _ in
    print("\u{1B}[?25h\u{1B}[2J\u{1B}[H", terminator: "")
    print("WiFi Signal Monitor stopped.")
    exit(0)
}

print("\u{1B}[?25l", terminator: "")

while true {
    let info = fetchWiFiInfo()
    if let info = info {
        history.append(info.rssi)
        if history.count > maxHistory { history.removeFirst() }
    }
    render(info: info, history: history)
    Thread.sleep(forTimeInterval: 1.0)
}
