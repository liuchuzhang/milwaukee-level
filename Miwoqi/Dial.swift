import SwiftUI

extension Color {
    init(rgb hex: UInt32) {
        self.init(red: Double(hex >> 16) / 255, green: Double(hex >> 8 & 255) / 255,
                  blue: Double(hex & 255) / 255)
    }
}

struct Dial: View {
    var reading: Reading?
    var tolerance: Double
    var decimals: Int
    var battery: Double
    var soundOn: Bool
    var paused: Bool
    var screenRotation: Double

    private var error: Double { reading?.error ?? 0 }
    private var aligned: Bool { reading != nil && abs(error) <= tolerance }
    private var accent: Color { Color(rgb: reading?.pinned == true ? 0x40bcff : 0x51ed76) }
    private var ink: Color { aligned ? Color(rgb: 0x06190d) : .white }
    private var angle: String {
        guard let reading else { return "—" }
        return String(format: "%.*f°", decimals, abs(reading.angle))
    }

    var body: some View {
        GeometryReader { proxy in
            let scale = min(proxy.size.width, proxy.size.height) / 320
            ZStack {
                bezel
                face
                    .frame(width: 266, height: 266)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(.black.opacity(0.8), lineWidth: 2))
                Circle().fill(LinearGradient(colors: [.white.opacity(0.11), .clear, .clear],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 264, height: 264)
            }
            .frame(width: 320, height: 320)
            .scaleEffect(scale)
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("当前角度 \(angle)，\(feedback)")
    }

    private var bezel: some View {
        ZStack {
            Circle().fill(.linearGradient(colors: [.black, Color(rgb: 0x6e121b), .white.opacity(0.4)],
                                          startPoint: .top, endPoint: .bottom))
            Circle().fill(.black).padding(2)
            Circle().fill(AngularGradient(colors: [0x242426, 0x48484a, 0x161616, 0x343438,
                                                      0x151515, 0x484849, 0x242426].map(Color.init(rgb:)),
                                           center: .center))
                .padding(5)
            Circle().stroke(.black.opacity(0.85), lineWidth: 1).padding(10)
            Circle().stroke(.white.opacity(0.14), lineWidth: 0.75).padding(11)
            Circle().fill(.linearGradient(colors: [.black, Color(rgb: 0x151515), Color(rgb: 0x474749)],
                                          startPoint: .top, endPoint: .bottom)).padding(15)
            Circle().stroke(.black, lineWidth: 2).padding(16)
            Circle().stroke(.black, lineWidth: 4).padding(24)
        }
        .shadow(color: .black.opacity(0.46), radius: 4, y: 5)
    }

    private var face: some View {
        ZStack {
            Color(rgb: 0x101114)
            ForEach(0..<4, id: \.self) { index in
                Circle().trim(from: 0.0625, to: 0.1875)
                    .stroke(Color(rgb: 0x333539), lineWidth: 35)
                    .rotationEffect(.degrees(Double(index) * 90))
                Rectangle().fill(accent.opacity(index.isMultiple(of: 2) ? 1 : 0.55))
                    .frame(width: 10, height: index.isMultiple(of: 2) ? 6 : 3)
                    .offset(x: 128)
                    .rotationEffect(.degrees(Double(index) * 90))
            }
            if let r = reading, !r.flat {
                rimGuidance
            }
            Circle().fill(aligned ? accent : Color(rgb: 0x090a0c))
                .frame(width: 204, height: 204)
                .shadow(color: aligned ? accent.opacity(0.32) : .clear, radius: 9)
            if reading?.flat == true {
                planeGuidance
            } else {
                HStack(spacing: 0) {
                    Rectangle().frame(width: 41, height: 8)
                    Spacer()
                    Rectangle().frame(width: 41, height: 8)
                }
                .foregroundStyle(aligned ? accent : .white)
                .rotationEffect(.degrees(aligned ? 0 : error))
            }
            HStack(spacing: 7) {
                if battery >= 0 {
                    Battery(fraction: battery)
                }
                if soundOn { Image(systemName: "speaker.wave.2.fill").font(.system(size: 13)) }
                if paused { Image(systemName: "pause.fill").font(.system(size: 13)) }
            }
            .offset(y: -67)
            Text(angle)
                .font(.system(size: 60, weight: .medium).monospacedDigit())
                .tracking(-1.7).lineLimit(1).minimumScaleFactor(0.54)
                .frame(width: 178)
            Text(feedback)
                .font(.system(size: 14, weight: .semibold))
                .offset(y: 63)
        }
        .foregroundStyle(ink)
    }

    private var feedback: String {
        guard let reading else { return "等待读数" }
        if paused { return "读数已保持" }
        if aligned {
            if reading.pinned { return "已对准" }
            return abs(reading.target) == 90 ? "已垂直" : "已水平"
        }
        if reading.flat { return "双轴测量" }
        return (error > 0 ? "↻ " : "↺ ") + String(format: "%.2f°", abs(error))
    }

    private var rimGuidance: some View {
        ForEach(0..<2, id: \.self) { side in
            ZStack {
                Circle().trim(from: 0, to: 0.078)
                    .stroke(accent.opacity(aligned ? 0.9 : 0.65), lineWidth: 5)
                    .rotationEffect(.degrees(-14))
                    .padding(3)
                if !aligned {
                    ForEach(0..<3, id: \.self) { i in
                        Image(systemName: "chevron.compact.down")
                            .font(.system(size: 23, weight: .bold))
                            .foregroundStyle(accent.opacity(1 - Double(i) * 0.25))
                            .rotationEffect(.degrees(error > 0 ? 0 : 180))
                            .offset(x: 116)
                            .rotationEffect(.degrees((error > 0 ? -1 : 1) * (13 + Double(i) * 7)))
                    }
                }
            }
            .rotationEffect(.degrees(Double(side) * 180))
        }
    }

    private var planeGuidance: some View {
        let x = reading?.dx ?? 0
        let y = reading?.dy ?? 0
        return ZStack {
            Circle().stroke(Color.white.opacity(0.24), lineWidth: 1).padding(15)
            if !aligned {
                Image(systemName: "arrow.up").font(.system(size: 21, weight: .heavy))
                    .foregroundStyle(accent)
                    .offset(y: -117)
                    .rotationEffect(.degrees(atan2(x, y) * 180 / .pi + screenRotation))
            }
        }
    }
}

struct Battery: View {
    let fraction: Double
    var body: some View {
        HStack(spacing: 1) {
            RoundedRectangle(cornerRadius: 2)
                .strokeBorder(lineWidth: 1.5)
                .frame(width: 26, height: 13)
                .overlay(alignment: .leading) {
                    Rectangle().frame(width: 20 * max(0, min(1, fraction)), height: 7).padding(.leading, 3)
                }
            Rectangle().frame(width: 2, height: 6)
        }
    }
}
