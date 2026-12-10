import AppKit
import WebKit

let arguments = CommandLine.arguments
guard arguments.count == 5, let width = Int(arguments[3]), let height = Int(arguments[4]) else {
    FileHandle.standardError.write("usage: render.swift page.html output.png width height\n".data(using: .utf8)!)
    exit(2)
}
let pageURL = URL(fileURLWithPath: arguments[1])
let outputURL = URL(fileURLWithPath: arguments[2])

final class Renderer: NSObject, WKNavigationDelegate {
    let webView: WKWebView
    let size: NSSize

    init(size: NSSize) {
        self.size = size
        webView = WKWebView(frame: NSRect(origin: .zero, size: size))
        super.init()
        webView.setValue(false, forKey: "drawsBackground")
        webView.navigationDelegate = self
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        webView.evaluateJavaScript("document.fonts.ready.then(() => true)") { _, _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { self.capture() }
        }
    }

    func capture() {
        let configuration = WKSnapshotConfiguration()
        configuration.rect = NSRect(origin: .zero, size: size)
        webView.takeSnapshot(with: configuration) { image, error in
            guard let image else {
                FileHandle.standardError.write("snapshot failed: \(String(describing: error))\n".data(using: .utf8)!)
                exit(1)
            }
            let pixels = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(self.size.width), pixelsHigh: Int(self.size.height),
                                          bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                          colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: pixels)
            NSGraphicsContext.current?.imageInterpolation = .high
            image.draw(in: NSRect(origin: .zero, size: self.size))
            NSGraphicsContext.restoreGraphicsState()
            try! pixels.representation(using: .png, properties: [:])!.write(to: outputURL)
            exit(0)
        }
    }
}

let application = NSApplication.shared
let renderer = Renderer(size: NSSize(width: width, height: height))
let window = NSWindow(contentRect: NSRect(x: -10000, y: -10000, width: width, height: height), styleMask: [.borderless], backing: .buffered, defer: false)
window.contentView = renderer.webView
window.orderBack(nil)
renderer.webView.loadFileURL(pageURL, allowingReadAccessTo: pageURL.deletingLastPathComponent())
DispatchQueue.main.asyncAfter(deadline: .now() + 30) { exit(3) }
application.run()
