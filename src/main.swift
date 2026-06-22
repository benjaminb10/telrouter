import AppKit

let template = Bundle.main.object(forInfoDictionaryKey: "TRURLTemplate") as? String
    ?? "https://wa.me/{number}"

class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleURLEvent(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
    }

    @objc func handleURLEvent(_ event: NSAppleEventDescriptor,
                              withReplyEvent reply: NSAppleEventDescriptor) {
        defer { NSApp.terminate(nil) }
        guard let raw = event.paramDescriptor(forKeyword: AEKeyword(keyDirectObject))?.stringValue
        else { return }
        let digits = raw.filter { $0.isNumber }
        guard !digits.isEmpty else { return }
        let urlString = template.replacingOccurrences(of: "{number}", with: digits)
        if let url = URL(string: urlString) {
            NSWorkspace.shared.open(url)
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
