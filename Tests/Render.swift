import SwiftUI
import AppKit
@main struct Render {
    @MainActor static func main() throws {
        let icon = ZStack {
            Color(rgb:0xcf1023)
            Rectangle().fill(.black.opacity(0.5)).frame(height: 1)
            Dial(reading:.edge(0),tolerance:0.1,decimals:2,battery:0.84,soundOn:false,paused:false,screenRotation:0).frame(width:306,height:306)
        }.frame(width:360,height:360)
        let r = ImageRenderer(content:icon)
        r.scale = 1024.0 / 360.0
        r.isOpaque = true
        try NSBitmapImageRep(cgImage:r.cgImage!).representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"Miwoqi/Assets.xcassets/AppIcon.appiconset/AppIcon.png"))
        for factor in [2, 3] {
            r.scale = CGFloat(60 * factor) / 360.0
            let bitmap = NSBitmapImageRep(cgImage: r.cgImage!)
            let url = URL(fileURLWithPath: "Miwoqi/Level60@\(factor)x.png")
            try bitmap.representation(using: .png, properties: [:])!.write(to: url)
        }
        for (file, angle, pin, w, h) in [("Horizontal",0.0,nil,760,350), ("Tilt", -2.45, nil, 390,740),("Pin",30.0,30.0,760,350)] {
            let panel = Panel(reading: .edge(angle,pin: pin), tolerance: 0.1, decimals: 2, battery: 0.74, soundOn: true, paused: false, demo: false, screenRotation: 0, problem: nil,onSound:{},onPin:{},onHold:{},onSettings:{},onRetry:{})
            let renderer = ImageRenderer(content: panel.frame(width: CGFloat(w), height: CGFloat(h)))
            renderer.scale = 2
            let data = NSBitmapImageRep(cgImage:renderer.cgImage!).representation(using:.png,properties:[:])!
            try data.write(to: URL(fileURLWithPath:"Preview/\(file).png"))
        }
    }
}
