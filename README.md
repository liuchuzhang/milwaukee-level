# Milwaukee Level · 米沃奇水平尺

把 iPhone 的长边贴在待测物上，就能看角度、听提示音。接近水平时，短滴声会加快。对准后，圆屏变绿，手机每两秒响两声。用「定角」记录一段坡度，还可以把它复制到另一处。

这是参考 Milwaukee REDSTICK 数显水平尺制作的非官方 iPhone App。界面使用 SwiftUI，倾角来自 Core Motion 融合的运动传感器数据。测量和声音合成都在本机完成，无需联网。

![横屏下的水平尺，绿色圆屏显示 0.00°](Preview/Horizontal.png)

[查看竖屏偏斜效果](Preview/Tilt.png) · [查看蓝色定角屏幕](Preview/Pin.png) · [试听 8 秒合成音](Preview/level.wav) · [对照实机视频](https://www.bilibili.com/video/BV1V3isBUEnz/)

## 快速运行

需要安装 Xcode 的 Mac 和 iOS 16.0 或更高版本的 iPhone 或模拟器。工程没有第三方依赖。

1. 在 Xcode 中打开 [Miwoqi.xcodeproj](Miwoqi.xcodeproj)，选择 `Miwoqi` Scheme。
2. **用模拟器体验**时，选择一台 iPhone 模拟器，按 ⌘R。拖动底部滑块从 −12° 移向 0°，再滑到 +3°，可以听到慢滴、快滴、到位双响和越过目标后的变调。
3. **用真机测量**时，在 Xcode 设置中登录 Apple 账号，在 `Miwoqi → Signing & Capabilities` 选择自己的 Team。默认 Bundle ID 为 `com.liuchuzhang.miwoqi.level`。如果注册失败，改用自己团队可用的唯一标识符。
4. 连接并解锁 iPhone，按系统提示完成配对、开启开发者模式。选择这台 iPhone，按 ⌘R 安装运行。Xcode 需支持手机的 iOS 版本。

首次打开若提示「不受信任的开发者」，请在 iPhone 的「设置 → 通用 → VPN 与设备管理 → 开发者 App」中核对并信任自己的开发账号。使用免费个人团队签名时，[Apple 规定开发描述文件有效期为 7 天](https://developer.apple.com/help/account/basics/about-your-developer-account/)。到期后用相同的 Team 和 Bundle ID 重新构建、安装即可。

## 使用方法

| 想做什么 | 操作 | 屏幕反馈 |
| --- | --- | --- |
| 检查水平或垂直 | 用手机长边贴住待测边，保持屏幕侧立 | 自动选择 0° 或 90°，对准后变绿 |
| 检查桌面 | 屏幕朝上平放，避开摄像头凸起 | 显示双轴合成倾角，箭头指向低侧 |
| 复制坡度 | 侧立时点「定角」，移到另一处调整，完成后再点一次取消 | 到达记录的角度时变蓝 |
| 测指定坡度 | 在「设置 → 侧边目标」中选 ±22.5°、±30° 或 ±45° | 显示目标角度与当前偏差 |
| 记录不方便直接查看的读数 | 点「保持」，移开手机查看，再点「继续」 | 冻结读数并暂停声音 |

**校准**时，先关闭模拟角度，将手机放在已知水平的基准面上。保持静止，偏差小于 5° 时，在设置中点「以当前姿态校零」。侧边和平面分别保存零点，可用「恢复出厂零点」清除。

默认调平容差为 ±0.10°，还可选择 ±0.05°、±0.20° 或 ±0.50°。容差决定何时变色和响双声。显示两位小数并不保证达到 0.01° 的测量精度。测量时避开侧键、手机壳和摄像头凸起，等读数稳定后再判断。

## 提示音

App 使用 Swift 根据[实机短片](https://www.bilibili.com/video/BV1V3isBUEnz/)的频谱合成提示音，未嵌入第三方录音。视频约第 5 秒和第 7 秒可听到清晰的到位双响。

| 与目标的绝对偏差 | 提示音 |
| --- | --- |
| 大于 10° | 静音 |
| 大于 5°，不超过 10° | 每 250 毫秒短滴一次 |
| 超出容差，不超过 5° | 每 125 毫秒短滴一次 |
| 在容差内 | 每 2 秒双响一次，两声相隔 300 毫秒 |

目标两侧的短滴频率分别约为 2793 Hz 和 3495 Hz，到位音主频约为 1567 Hz。慢滴周期、谐波强度和衰减为近似设置。[原厂操作手册](https://documents.milwaukeetool.com/58-14-0575D1.pdf)的 Audio Leveling 一节描述了提示规则，未给出具体频率。

**听不到声音时**，先关闭 iPhone 静音模式，调高媒体音量，再点「设置 → 试听合成提示音」。打开设置、保持读数或将 App 切到后台都会暂停实时测量提示音。

## 开发与验证

| 文件 | 用途 |
| --- | --- |
| [Measurement.swift](Miwoqi/Measurement.swift) | 重力数据滤波、倾角计算、零点校准 |
| [LevelModel.swift](Miwoqi/LevelModel.swift) | Core Motion 采样、模拟模式、读数保持和状态管理 |
| [Tone.swift](Miwoqi/Tone.swift) · [Sound.swift](Miwoqi/Sound.swift) | 提示音阈值、波形合成和播放 |
| [Dial.swift](Miwoqi/Dial.swift) · [Panel.swift](Miwoqi/Panel.swift) | 圆屏、方向标记、横竖屏布局和按键 |
| [MiwoqiApp.swift](Miwoqi/MiwoqiApp.swift) | App 入口、设置和屏幕方向处理 |

在项目根目录运行以下脚本。预览图使用示例读数。

```sh
# 检查角度、翻转、校准、声音阈值和波形，重新生成 Preview/level.wav
./Tests/run.sh

# 用 SwiftUI 重新渲染预览图和 App 图标
./Tests/render.sh
```

仅检查 iPhone 构建时，可跳过签名。生成的产物需签名后才能安装到真机。Debug 使用 PNG 图标，Release 使用资源目录，需要与 Xcode 匹配的 iOS 平台组件。

```sh
xcodebuild -project Miwoqi.xcodeproj -target Miwoqi -configuration Debug -sdk iphoneos \
  SYMROOT="$PWD/.build/device-run/products" OBJROOT="$PWD/.build/device-run/objects" \
  CODE_SIGNING_ALLOWED=NO build
```

## 设计参考

- [原厂白皮书](References/Whitepaper.pdf)第 2 页展示圆屏和容差，第 3 页展示按键。[官网原件](https://www.milwaukeetool.com/~/media/PDFs/RedStick/REDSTICK%20Digital%20Whitepaper.pdf)
- [原厂快速指南](References/QuickStart.pdf)第 1 页展示菜单和 PIN 模式，第 2 页展示实物。[官网原件](https://www.milwaukeetool.com/-/media/PDFs/RedStick/QS-guide.pdf)
- [原设计团队 Tactile 的案例](https://tactileinc.com/work/milwaukee-redstick-digital-level/) · [美沃奇工业工具的 PIN 演示](https://www.bilibili.com/video/BV1Nt6LBDELs/)

参考文件仅供查阅，不打包进 App。
