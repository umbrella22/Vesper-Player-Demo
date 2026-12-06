// Query WindowServer on the CI runner only; do not read window titles or pixels.
import CoreGraphics
import Foundation
guard CommandLine.arguments.count == 2, let pid = Int(CommandLine.arguments[1]) else { exit(2) }
for _ in 0..<60 {
    let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
    if windows.contains(where: { window in
        guard window[kCGWindowOwnerPID as String] as? Int == pid,
              window[kCGWindowLayer as String] as? Int == 0,
              let rect = window[kCGWindowBounds as String] as? [String: CGFloat] else { return false }
        return rect["Width", default: 0] >= 300 && rect["Height", default: 0] >= 160
    }) {
        print("Visible window from mounted Vesper.app"); exit(0)
    }
    Thread.sleep(forTimeInterval: 0.5)
}
exit(1)
