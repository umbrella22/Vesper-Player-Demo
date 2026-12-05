import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    titlebarAppearsTransparent = true
    titleVisibility = .hidden
    titlebarSeparatorStyle = .none
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)
    let area = (self.screen ?? NSScreen.main)?.visibleFrame.size ?? NSSize(width: 1200, height: 760)
    self.setContentSize(NSSize(width: min(1040, area.width * 0.86), height: min(650, area.height * 0.84)))
    self.center()

    let caption = FlutterMethodChannel(name: "vesper.tv/window_chrome", binaryMessenger: flutterViewController.engine.binaryMessenger)
    caption.setMethodCallHandler { [weak self] call, reply in
      guard call.method == "setCaptionVisible", let visible = call.arguments as? Bool else {
        reply(FlutterMethodNotImplemented)
        return
      }
      for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
        self?.standardWindowButton(button)?.isHidden = !visible
      }
      reply(nil)
    }
    RegisterGeneratedPlugins(registry: flutterViewController)
    super.awakeFromNib()
  }
}
