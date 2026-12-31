// The front app's own menus, for the top bar.
//   menus list      its process id, then one line per menu: position, width, title
//   menus open N    opens menu N, where 1 is the app's own menu and 2 is usually File
// Build: swiftc -O menus.swift -o menus
import AppKit

func value(_ element: AXUIElement, _ name: String) -> AnyObject? {
    var result: AnyObject?
    AXUIElementCopyAttributeValue(element, name as CFString, &result)
    return result
}

let arguments = CommandLine.arguments
guard arguments.count > 1, let app = NSWorkspace.shared.frontmostApplication else { exit(1) }
let element = AXUIElementCreateApplication(app.processIdentifier)
AXUIElementSetMessagingTimeout(element, 1) // don't wait on a frozen app
guard let bar = value(element, "AXMenuBar"),
    let menus = value(bar as! AXUIElement, "AXChildren") as? [AXUIElement] else { exit(1) }

if arguments[1] == "open", arguments.count > 2, let index = Int(arguments[2]), menus.indices.contains(index) {
    AXUIElementPerformAction(menus[index], "AXPress" as CFString)
} else if arguments[1] == "list" {
    print(app.processIdentifier)
    for menu in menus.dropFirst() { // the first is the Apple menu
        var position = CGPoint.zero, size = CGSize.zero
        guard let title = value(menu, "AXTitle") as? String,
            let p = value(menu, "AXPosition"), let s = value(menu, "AXSize") else { continue }
        AXValueGetValue(p as! AXValue, .cgPoint, &position)
        AXValueGetValue(s as! AXValue, .cgSize, &size)
        print(Int(position.x), Int(size.width), title.replacingOccurrences(of: "\n", with: " "), separator: "\t")
    }
}
