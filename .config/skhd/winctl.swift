// winctl: read and set the focused window's frame through the macOS
// Accessibility API. A compiled stand-in for `osascript` + System Events,
// which costs a few hundred ms per call; this takes a few ms.
//
// It only touches the focused window's position and size, and needs the
// Accessibility permission of the app that runs it (skhd).
//
// Built on demand by ./winctl (the wrapper next to this file).
//
// Usage:
//   winctl frame               print "x, y, w, h" (points, top-left origin)
//   winctl set X Y W H         move and resize
//   winctl center FRACTION     square of FRACTION * screen height, centered
//                              on the window's screen
//   winctl grow DW DH          grow (or shrink, negative) around the center,
//                              kept inside the window's screen

import AppKit
import ApplicationServices

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(("winctl: " + message + "\n").data(using: .utf8)!)
    exit(1)
}

guard AXIsProcessTrusted() else {
    fail("no Accessibility permission for the app running this (System Settings > Privacy & Security > Accessibility)")
}

func focusedWindow() -> AXUIElement {
    guard let app = NSWorkspace.shared.frontmostApplication else { fail("no frontmost app") }
    let axApp = AXUIElementCreateApplication(app.processIdentifier)
    for attribute in [kAXFocusedWindowAttribute, kAXMainWindowAttribute] {
        var value: CFTypeRef?
        if AXUIElementCopyAttributeValue(axApp, attribute as CFString, &value) == .success,
           let window = value, CFGetTypeID(window) == AXUIElementGetTypeID() {
            return (window as! AXUIElement)
        }
    }
    fail("the frontmost app has no focused window")
}

func frame(of window: AXUIElement) -> CGRect {
    var posValue: CFTypeRef?
    var sizeValue: CFTypeRef?
    var origin = CGPoint.zero
    var size = CGSize.zero
    guard AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &posValue) == .success,
          AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sizeValue) == .success,
          AXValueGetValue(posValue as! AXValue, .cgPoint, &origin),
          AXValueGetValue(sizeValue as! AXValue, .cgSize, &size)
    else { fail("cannot read the window's frame") }
    return CGRect(origin: origin, size: size)
}

func setFrame(of window: AXUIElement, to rect: CGRect) {
    var origin = rect.origin
    var size = rect.size
    let posValue = AXValueCreate(.cgPoint, &origin)!
    let sizeValue = AXValueCreate(.cgSize, &size)!
    // Size, position, then size again: macOS clamps a size that doesn't fit
    // at the window's current position
    AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
    AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, posValue)
    AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
}

// Usable area (without menu bar and Dock) of the screen holding the window,
// in Accessibility coordinates: origin at the top left of the primary screen
func screenArea(for rect: CGRect) -> CGRect {
    let screens = NSScreen.screens
    guard let primaryHeight = screens.first?.frame.height else { fail("no screens") }
    let areas = screens.map { screen -> CGRect in
        let f = screen.visibleFrame
        return CGRect(x: f.minX, y: primaryHeight - f.maxY, width: f.width, height: f.height)
    }
    let center = CGPoint(x: rect.midX, y: rect.midY)
    if let area = areas.first(where: { $0.contains(center) }) { return area }
    func overlap(_ a: CGRect) -> CGFloat { let i = a.intersection(rect); return i.isNull ? 0 : i.width * i.height }
    return areas.max { overlap($0) < overlap($1) } ?? areas[0]
}

// Keep a rect inside an area, shrinking it first if it is too big
func fit(_ rect: CGRect, in area: CGRect) -> CGRect {
    var r = rect
    r.size.width = min(r.width, area.width)
    r.size.height = min(r.height, area.height)
    r.origin.x = max(area.minX, min(r.minX, area.maxX - r.width))
    r.origin.y = max(area.minY, min(r.minY, area.maxY - r.height))
    return r.integral
}

func number(_ s: String) -> CGFloat {
    guard let d = Double(s) else { fail("not a number: \(s)") }
    return CGFloat(d)
}

let args = Array(CommandLine.arguments.dropFirst())
let window = focusedWindow()

switch (args.first, args.count) {
case ("frame", 1):
    let r = frame(of: window)
    print("\(Int(r.minX)), \(Int(r.minY)), \(Int(r.width)), \(Int(r.height))")

case ("set", 5):
    setFrame(of: window, to: CGRect(x: number(args[1]), y: number(args[2]),
                                    width: number(args[3]), height: number(args[4])))

case ("center", 2):
    let fraction = number(args[1])
    guard fraction > 0, fraction <= 1 else { fail("FRACTION must be in (0, 1]") }
    let area = screenArea(for: frame(of: window))
    let side = min(area.height * fraction, area.width)
    setFrame(of: window, to: fit(CGRect(x: area.midX - side / 2, y: area.midY - side / 2,
                                        width: side, height: side), in: area))

case ("grow", 3):
    let current = frame(of: window)
    let area = screenArea(for: current)
    let minSide: CGFloat = 200
    let width = max(minSide, current.width + number(args[1]))
    let height = max(minSide, current.height + number(args[2]))
    setFrame(of: window, to: fit(CGRect(x: current.midX - width / 2, y: current.midY - height / 2,
                                        width: width, height: height), in: area))

default:
    fail("usage: winctl frame | set X Y W H | center FRACTION | grow DW DH")
}
