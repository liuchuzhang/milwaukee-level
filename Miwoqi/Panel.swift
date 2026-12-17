import SwiftUI

struct Panel: View {
    var reading: Reading?
    var tolerance: Double
    var decimals: Int
    var battery: Double
    var soundOn: Bool
    var paused: Bool
    var demo: Bool
    var screenRotation: Double
    var problem: String?
    var onSound: () -> Void
    var onPin: () -> Void
    var onHold: () -> Void
    var onSettings: () -> Void
    var onRetry: () -> Void

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height
            let w = geo.size.width
            let h = geo.size.height
            let size = wide ? min(w * 0.405, h * 0.94) : min(w * 0.86, h * 0.49)
            ZStack {
                Casework()
                    .ignoresSafeArea()
                if wide {
                    HStack(spacing: 10) {
                        VStack(spacing: 16) {
                            brand
                            status
                            gauge
                        }
                        .frame(maxWidth: .infinity)
                        dial(size)
                        keys(wide: true)
                            .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 12)
                } else {
                    VStack(spacing: 4) {
                        HStack {
                            brand
                            Spacer()
                            status
                        }.padding(.horizontal, 7)
                        Spacer(minLength: 0)
                        gauge
                        Spacer(minLength: 0)
                        dial(size)
                        Spacer(minLength: 0)
                        keys(wide: false)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, max(22, w * 0.074))
                    .padding(.vertical, h * 0.027)
                }
            }
        }
    }

    private var brand: some View {
        VStack(alignment: .leading, spacing: 2) {
            (Text("RED").fontWeight(.black) + Text("STICK").fontWeight(.regular))
                .font(.system(size: 26).width(.condensed)).italic().tracking(-0.6)
            Text("米沃奇  电子水平尺").font(.system(size: 11, weight: .bold)).tracking(1.3)
        }
        .foregroundStyle(.white)
        .lineLimit(1).minimumScaleFactor(0.65)
        .shadow(color: .black.opacity(0.25), radius: 1, y: 1)
    }

    private var status: some View {
        HStack(spacing: 7) {
            Circle().fill(paused || demo ? Color.yellow : reading == nil ? .gray : Color(rgb: 0x66fd8b))
                .frame(width: 8, height: 8)
                .overlay(Circle().stroke(.black.opacity(0.45), lineWidth: 1))
            Text(paused ? "保持" : demo ? "模拟" : reading == nil ? "待机" : reading?.flat == true ? "平面" : "侧边")
                .font(.system(size: 13, weight: .semibold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 11).padding(.vertical, 6)
        .background(.black.opacity(0.29), in: Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.2), lineWidth: 0.8))
    }

    private func dial(_ size: Double) -> some View {
        ZStack {
            Rectangle().fill(.black.opacity(0.46)).frame(height: 1)
                .shadow(color: .white.opacity(0.8), radius: 0.5, y: 1).padding(.horizontal, -60)
            Dial(reading: reading, tolerance: tolerance, decimals: decimals, battery: battery,
                 soundOn: soundOn, paused: paused, screenRotation: screenRotation)
                .frame(width: size, height: size)
            if let problem {
                Button(action: onRetry) {
                    VStack(spacing: 9) {
                        Text(problem)
                        Label("重试", systemImage: "arrow.clockwise")
                    }
                    .font(.system(size: 13, weight: .medium)).foregroundStyle(.white)
                    .multilineTextAlignment(.center).padding(10)
                    .frame(width: size * 0.6, height: size * 0.45)
                    .background(Color(rgb: 0x090a0c))
                }.buttonStyle(.plain)
            }
        }
        .frame(height: size)
    }

    private var gauge: some View {
        let e = reading?.error ?? 0
        let pin = reading?.pinned == true
        let highlight = Color(rgb: pin ? 0x55c9ff : 0x68ee95)
        return VStack(spacing: 7) {
            HStack {
                Text(reading?.flat == true ? "双轴" : pin ? "PIN" : "目标")
                Text(String(format: "%.2f°", pin ? reading?.target ?? 0 : abs(reading?.target ?? 0)))
                Spacer(minLength: 2)
                Text(String(format: "±%.2f°", tolerance))
            }
            .foregroundStyle(Color(rgb: 0xdce4e8)).font(.system(size: 13, weight: .medium).monospacedDigit())
            .lineLimit(1).minimumScaleFactor(0.75)
            GeometryReader { geo in
                let length = geo.size.width - 16
                ZStack {
                    Capsule().fill(.black)
                    ForEach(0..<21, id: \.self) { i in
                        Rectangle().fill(i == 10 ? highlight : .white.opacity(0.5))
                            .frame(width: i == 10 ? 2 : 1, height: i % 5 == 0 ? 14 : 6)
                            .offset(x: length * CGFloat(i - 10) / 20)
                    }
                    if reading != nil {
                        Capsule().fill(abs(e) <= tolerance ? highlight : Color.white)
                            .frame(width: 14, height: 10)
                            .shadow(color: .black, radius: 1)
                            .offset(x: max(-1, min(e / 5, 1)) * length / 2)
                    }
                }
            }.frame(height: 16)
        }
        .padding(.horizontal, 16).padding(.vertical, 11)
        .background(Color(rgb: 0x191b1e), in: RoundedRectangle(cornerRadius: 11))
        .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(.black, lineWidth: 3))
        .overlay(RoundedRectangle(cornerRadius: 11).stroke(.white.opacity(0.23), lineWidth: 1).offset(y: 1))
        .frame(maxWidth: 320)
    }

    private func keys(wide: Bool) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: wide ? 2 : 4), spacing: 6) {
            key(soundOn ? "speaker.wave.2.fill" : "speaker.slash.fill", soundOn ? "声音开" : "声音关",
                active: soundOn, action: onSound)
            key("scope", reading?.pinned == true ? "取消 PIN" : "定角", active: reading?.pinned == true, action: onPin)
                .disabled(paused || reading == nil || reading?.flat == true)
            key(paused ? "play.fill" : "pause.fill", paused ? "继续" : "保持", active: paused, action: onHold)
                .disabled(reading == nil)
            key("slider.horizontal.3", "设置", action: onSettings)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color(rgb: 0x161618)))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.black, lineWidth: 3))
        .overlay(RoundedRectangle(cornerRadius: 15).inset(by: 4).stroke(.white.opacity(0.16), lineWidth: 1))
        .shadow(color: .black.opacity(0.46), radius: 3, y: 4)
        .frame(maxWidth: wide ? 190 : 360)
    }

    private func key(_ icon: String, _ title: String, active: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: icon).font(.system(size: 22, weight: .semibold)).frame(height: 25)
                Text(title).font(.system(size: 12, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.74)
            }
            .frame(maxWidth: .infinity).frame(height: 72)
            .contentShape(Rectangle())
        }
        .buttonStyle(ToolKey(active: active))
    }
}

private struct ToolKey: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    let active: Bool
    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        configuration.label
            .foregroundStyle(active ? Color(rgb: 0x7cecff) : .white)
            .opacity(enabled ? 1 : 0.38)
            .background(RoundedRectangle(cornerRadius: 9).fill(.linearGradient(
                colors: [Color(rgb: 0x464649), Color(rgb: 0x262628)],
                startPoint: down ? .bottom : .top, endPoint: down ? .top : .bottom)))
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(.white.opacity(0.13), lineWidth: 1))
            .shadow(color: .black, radius: 1, y: down ? 0 : 3)
            .offset(y: down ? 2 : 0)
    }
}

private struct Casework: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [0x950315, 0xd20a20, 0xe6192c, 0xc4071f, 0x9f0618].map(Color.init(rgb:)),
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            HStack(spacing: 0) {
                rail
                Spacer()
                rail.rotationEffect(.degrees(180))
            }
            VStack(spacing: 0) {
                rib
                Spacer()
                rib.rotationEffect(.degrees(180))
            }
        }
    }

    private var rail: some View {
        LinearGradient(colors: [0x6b0310, 0xaa1220, 0xec2833, 0xf9444b, 0x96000b, 0xc91122].map(Color.init(rgb:)),
                       startPoint: .leading, endPoint: .trailing).frame(width: 13)
    }
    private var rib: some View {
        LinearGradient(colors: [0x4b4c51, 0xd2d3d6, 0x888b90, 0xedeef0, 0x4a4b50, 0x760213].map(Color.init(rgb:)),
                       startPoint: .top, endPoint: .bottom).frame(height: 10)
    }
}
