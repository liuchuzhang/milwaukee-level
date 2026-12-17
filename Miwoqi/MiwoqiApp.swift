import SwiftUI

@main
struct MiwoqiApp: App {
    var body: some Scene {
        WindowGroup { LevelView() }
    }
}

struct LevelView: View {
    @StateObject private var model = LevelModel()
    @Environment(\.scenePhase) private var phase
    @AppStorage("decimals") private var decimals = 2
    @State private var battery = -1.0
    @State private var rotation = 0.0

    var body: some View {
        VStack(spacing: 0) {
            Panel(reading: model.reading, tolerance: model.tolerance, decimals: decimals,
                  battery: battery, soundOn: model.soundOn, paused: model.paused, demo: model.demo,
                  screenRotation: rotation, problem: model.problem,
                  onSound: { model.soundOn.toggle() },
                  onPin: { model.pin(model.meter.pin == nil ? model.reading?.angle : nil) },
                  onHold: model.hold, onSettings: { model.inMenu = true }, onRetry: model.start)
            if model.demo {
                HStack(spacing: 15) {
                    Text("模拟角度").font(.caption.bold())
                    Slider(value: $model.demoAngle, in: -12...12, step: 0.05)
                        .accessibilityLabel("模拟角度")
                    Button("调平") { model.demoAngle = 0 }.frame(minHeight: 44)
                }
                .padding(.horizontal, 24).background(.black).tint(.cyan)
                .disabled(model.paused)
            }
        }
        .background(.black)
        .background(RotationReader(rotation: $rotation))
        .preferredColorScheme(.dark)
        .onAppear {
            UIDevice.current.isBatteryMonitoringEnabled = true
            battery = Double(UIDevice.current.batteryLevel)
            model.setActive(phase == .active)
        }
        .onDisappear {
            model.setActive(false)
            UIDevice.current.isBatteryMonitoringEnabled = false
        }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.batteryLevelDidChangeNotification)) { _ in
            battery = Double(UIDevice.current.batteryLevel)
        }
        .onChange(of: phase) { model.setActive($0 == .active) }
        .sheet(isPresented: $model.inMenu) {
            Options(model: model, decimals: $decimals)
        }
        .alert("播放失败，请检查音频设备", isPresented: $model.audioError) { Button("好") {} }
    }
}

// Read the orientation of this window, including when iOS rotation lock is on.
private struct RotationReader: UIViewRepresentable {
    @Binding var rotation: Double
    class Reader: UIView {
        var report: ((Double) -> Void)?
        override func layoutSubviews() {
            super.layoutSubviews()
            guard let orientation = window?.windowScene?.interfaceOrientation else { return }
            let degrees: Double
            switch orientation {
            case .landscapeLeft: degrees = 90
            case .landscapeRight: degrees = -90
            case .portraitUpsideDown: degrees = 180
            default: degrees = 0
            }
            DispatchQueue.main.async { self.report?(degrees) }
        }
    }
    func makeUIView(context: Context) -> Reader {
        let reader = Reader()
        reader.report = { if rotation != $0 { rotation = $0 } }
        return reader
    }
    func updateUIView(_ uiView: Reader, context: Context) {}
}

private struct Options: View {
    @ObservedObject var model: LevelModel
    @Binding var decimals: Int
    @State private var calibrated = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("测量提示音", isOn: $model.soundOn)
                    HStack {
                        Image(systemName: "speaker.fill")
                        Slider(value: $model.volume, in: 0.05...1).accessibilityLabel("提示音音量")
                        Image(systemName: "speaker.wave.3.fill")
                    }
                    Button(action: model.togglePreview) {
                        Label(model.previewing ? "停止试听" : "试听合成提示音", systemImage: model.previewing ? "stop.fill" : "play.fill")
                    }
                    Link("对照实机视频 · 前 8 秒", destination: URL(string: "https://www.bilibili.com/video/BV1V3isBUEnz/")!)
                } header: { Text("声音") } footer: {
                    Text("慢滴 → 快滴 → 调平双响 → 越过目标变调。请关闭 iPhone 静音模式。设置期间暂停测量提示音。")
                }
                Section {
                    Picker("调平容差", selection: $model.tolerance) {
                        ForEach([0.05, 0.1, 0.2, 0.5], id: \.self) { value in
                            Text(String(format: "±%.2f°", value)).tag(value)
                        }
                    }
                    Picker("显示位数", selection: $decimals) {
                        Text("0.0°").tag(1)
                        Text("0.00°").tag(2)
                    }
                    Picker("侧边目标", selection: Binding(get: { model.meter.pin }, set: model.pin)) {
                        Text("自动 0° / 90°").tag(Double?.none)
                        ForEach([22.5, 30, 45, -22.5, -30, -45], id: \.self) { a in
                            Text(String(format: "%g°", a)).tag(Optional(a))
                        }
                        if let pin = model.meter.pin, ![22.5, 30, 45, -22.5, -30, -45].contains(pin) {
                            Text(String(format: "PIN %.2f°", pin)).tag(Optional(pin))
                        }
                    }.disabled(model.paused)
                } header: { Text("测量") } footer: {
                    Text("将手机长边贴住被测物，按「定角」记录当前坡度，按「保持」冻结读数。平放时自动测双轴，箭头指向低侧。显示位数不代表测量精度。")
                }

                Section {
                    Button("以当前姿态校零") {
                        model.zero()
                        calibrated = true
                    }.disabled(!model.meter.canZero || model.paused || model.demo)
                    Button("恢复出厂零点") {
                        model.zero(reset: true)
                        calibrated = false
                    }.disabled(model.paused || model.demo)
                } header: { Text(calibrated ? "已保存零点" : "校准") } footer: {
                    Text("先将手机平放或用长边侧立于已知水平面，偏差小于 5° 时可校准。平面和侧边分别保存。注意避开摄像头凸起和按键。")
                }
                Section {
                    Toggle("模拟角度", isOn: $model.demo)
                    Link("原厂屏幕及按键示意", destination: URL(string: "https://www.milwaukeetool.com/~/media/PDFs/RedStick/REDSTICK%20Digital%20Whitepaper.pdf")!)
                } footer: {
                    Text("独立制作的非官方工具，参考 Milwaukee REDSTICK。模拟模式使用滑块，真机测量请关闭。")
                }
            }
            .navigationTitle("水平尺设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) {
                Button("完成") { model.inMenu = false }
            } }
            .alert("播放失败，请检查音频设备", isPresented: $model.audioError) { Button("好") {} }
        }.tint(.cyan)
    }
}
