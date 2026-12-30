import AppKit
import ApplicationServices

@_silgen_name("_AXUIElementGetWindow")
func AXUIElementGetWindow(_ element: AXUIElement, _ wid: UnsafeMutablePointer<CGWindowID>) -> AXError

let bundle = "com.todesktop.230313mzl4w4u92"
let mode = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "focus"
let arg = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : ""

guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundle).first else {
    fputs("cursor not running\n", stderr)
    exit(2)
}
let axApp = AXUIElementCreateApplication(app.processIdentifier)

func windows() -> [AXUIElement] {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(axApp, kAXWindowsAttribute as CFString, &value) == .success else {
        return []
    }
    return value as? [AXUIElement] ?? []
}

func stringAttr(_ el: AXUIElement, _ name: String) -> String {
    var value: CFTypeRef?
    AXUIElementCopyAttributeValue(el, name as CFString, &value)
    return value as? String ?? ""
}

func windowID(_ el: AXUIElement) -> CGWindowID {
    var wid: CGWindowID = 0
    _ = AXUIElementGetWindow(el, &wid)
    return wid
}

func raise(_ el: AXUIElement) {
    app.activate()
    AXUIElementPerformAction(el, kAXRaiseAction as CFString)
    AXUIElementSetAttributeValue(el, kAXMainAttribute as CFString, kCFBooleanTrue)
    AXUIElementSetAttributeValue(el, kAXFocusedAttribute as CFString, kCFBooleanTrue)
}

func title(_ el: AXUIElement) -> String {
    stringAttr(el, kAXTitleAttribute as String).replacingOccurrences(of: "\t", with: " ")
}

func document(_ el: AXUIElement) -> String {
    stringAttr(el, kAXDocumentAttribute as String).replacingOccurrences(of: "\t", with: " ")
}

// Classic editor windows are titled "name — workspace", or an empty window
// titled "Cursor". The agent surface has an empty title.
func isIDE(_ el: AXUIElement) -> Bool {
    let name = title(el)
    if name.contains(" — ") { return true }
    return name == "Cursor" && document(el).isEmpty
}

switch mode {
case "list":
    for window in windows() {
        let wid = windowID(window)
        if wid == 0 { continue }
        print("\(wid)\t\(title(window))\t\(document(window))")
    }
    exit(0)
case "raise":
    guard let targetID = CGWindowID(arg) else { exit(2) }
    guard let target = windows().first(where: { windowID($0) == targetID }) else { exit(1) }
    raise(target)
    exit(0)
case "focus":
    let all = windows().filter { windowID($0) != 0 }
    if let saved = CGWindowID(arg), let target = all.first(where: { windowID($0) == saved && isIDE($0) }) {
        raise(target)
        print(saved)
        exit(0)
    }
    guard let target = all.first(where: isIDE) else { exit(3) }
    let wid = windowID(target)
    raise(target)
    print(wid)
    exit(0)
default:
    fputs("usage: list | raise <cgWindowID> | focus [cgWindowID]\n", stderr)
    exit(2)
}
