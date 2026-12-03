# ipdw · iOS 待机显示（StandBy 复刻）

自己写一个横向放置、插着电就能当时钟用的待机显示 App。第一版先把「时间」做扎实：数字、翻页、指针、世界时钟四种表盘，配色可换，秒数/24 小时制可切，控制条点一下出、6 秒自动收起，收起后自动暗化并做像素微移防烧屏。右上角常驻一个设置按钮，可切浅色/深色/跟随系统，可关掉「长期显示不休眠」，可单独开关 OLED 防烧屏。

原生待机显示（StandBy）只能在系统锁屏层里跑，第三方 App 拿不到那一层，所以这里的做法是**「前台常亮待机」**：App 在前台时不自动熄屏、隐藏状态栏与小白条、只支持横屏、纯黑底省电。差别和真实限制见下面第 5 节，别指望它能像系统那样息屏后还亮着。

---

## 1. 当前版本能做到什么（v0.3）

| 能力 | 说明 |
| --- | --- |
| 数字表盘 | 超细字重超大字号，秒单独小字，12/24 小时制，日期 + 星期 |
| 翻页表盘 | 上下两半卡片 + 中缝，模仿实体翻页钟；秒可单独显示 |
| 指针表盘 | Canvas 手绘表圈、60 格刻度、时分秒三针，跟随设备时区 |
| 世界时钟 | 左侧本地时间，右侧最多 4 个城市（设置里勾选） |
| 配色 | 曜白 / 琥珀 / 夜红 / 薄荷 / 冰蓝 / 紫雾，每种都有深色、浅色两套色值 |
| 外观 | 跟随系统 / 浅色 / 深色（`preferredColorScheme`），设置里即时切换 |
| 设置入口 | 右上角齿轮图标常驻，收起控制条后只是变淡，随时点得到 |
| 常亮开关 | 「长期显示不休眠」可单独关掉；关掉后交给系统自动锁定 |
| 待机形态 | 只设计横屏（iPhone + iPad 共用比例布局）、隐藏状态栏与 Home 指示条、纯平面背景 |
| 暗化 | 控制条收起后叠加可调暗化层（0–85%） |
| 防烧屏 | 每 50 秒位移 ≤3pt + 0.6% 缩放呼吸 + 4.5% 亮度呼吸，可一键开关 |
| 电量 | 右上角电量胶囊，充电时显示闪电，模拟器上显示 `--` |
| 字体 | 全部使用 Apple 系统字体 SF Pro（`.system(size:weight:)`），数字启用等宽数位 |
| 设置 | JSON 存 `UserDefaults`，容错解码，改动即时落盘 |

## 2. 目录结构

```
ipdw/
├─ ipdw.xcodeproj/            # Xcode 16 工程（文件系统同步组，加文件不用改工程）
├─ project.yml                # XcodeGen 备用工程描述（Xcode 15 及更早用这个）
├─ ipdw/
│  ├─ ipdwApp.swift           # @main，注入 Store，外观与常亮跟随设置
│  ├─ Model/
│  │  ├─ Config.swift         # Appearance / ClockFace / ClockTheme / Palette / Config（Codable）
│  │  ├─ SettingsStore.swift  # ObservableObject + UserDefaults 持久化
│  │  ├─ PowerMonitor.swift   # 电量与充电状态
│  │  ├─ ClockFormat.swift    # 时间 → 文本（跟随时区/语言）
│  │  └─ CityCatalog.swift    # 世界时钟城市表（IANA 时区）
│  ├─ Support/
│  │  ├─ ScreenKeeper.swift   # 禁熄屏 / 屏幕亮度
│  │  └─ BurnInGuard.swift    # OLED 防烧屏：位移 / 缩放 / 亮度呼吸曲线
│  ├─ Views/
│  │  ├─ StandByRootView.swift   # 主界面：图层顺序、右上角入口、控制条、暗化、防烧屏
│  │  ├─ ClockStage.swift        # 表盘分发 + 统一内边距
│  │  ├─ DigitalClockView.swift
│  │  ├─ FlipClockView.swift
│  │  ├─ AnalogClockView.swift
│  │  ├─ WorldClockView.swift
│  │  ├─ BatteryBadge.swift
│  │  ├─ ControlBar.swift
│  │  ├─ SettingsButton.swift    # 右上角齿轮
│  │  ├─ SettingsSheet.swift
│  │  └─ StandByBackground.swift
│  └─ Assets.xcassets/        # AppIcon（脚本生成）、AccentColor
├─ tools/
│  ├─ make_icon.py            # 重新生成 1024×1024 图标
│  └─ check_project.py        # 括号平衡 / 工程 ID 交叉引用自检
└─ preview/index.html         # 浏览器里先看效果（不用 Mac 也能看）
```

## 3. 怎么跑起来

需要 **macOS + Xcode 16 或更新**（iOS 17 起）。Windows 上没法编译 iOS App，只能先看 `preview/index.html`。

1. 把整个 `ipdw` 目录拷到 Mac。
2. 双击 `ipdw.xcodeproj`。
3. 选中 `ipdw` target → `Signing & Capabilities` → 勾 `Automatically manage signing`，`Team` 选你自己的 Apple ID（免费账号即可，签名有效期 7 天）。
   - 如果 Bundle Identifier `com.yzd.ipdw` 冲突，改成 `com.你的名字.ipdw`。
4. 顶部选真机（模拟器上电量是 `--`，也测不出「插电」状态），`Cmd + R`。
5. 手机横过来放支架上、插着电，就是待机钟了。

真机上还要做两件事，否则撑不住：

- `设置 → 显示与亮度 → 自动锁定` 改成 **永不**（App 只能在前台阻止熄屏，系统级自动锁定仍会生效）。
- 想要彻底锁死在时钟界面：`设置 → 辅助功能 → 引导式访问` 打开，进 App 后连按三次侧边键启用。这样别人碰不到别的 App，也不会误退。

**打不开工程怎么办**：工程用的是 Xcode 16 的 `objectVersion = 77`（文件系统同步组）。如果你的 Xcode 是 15 或更早，用备用方案：

```bash
brew install xcodegen
cd ipdw
xcodegen generate       # 会用 project.yml 重新生成 ipdw.xcodeproj
```

源码目录 `ipdw/` 不受影响，照样能用。

## 4. 关键实现点

**时间驱动**：主界面用 `TimelineView(.periodic(from: Date(), by: 1))`，每秒重建一次表盘；不需要自己管 Timer 生命周期，App 进后台自动停、回前台自动续。

**常亮**：`UIApplication.shared.isIdleTimerDisabled = true`，但只在「设置里开着长期显示」且「App 在前台」时成立：`applyAwake()` 里 `keepAwake && phase == .active`，`scenePhase` 变化、设置里的开关变化都会重新算一次。后台必须设回 false，否则系统可能直接干掉 App。

**外观**：`Config.appearance` 是 `system / light / dark`，映射成 `ColorScheme?` 交给 `.preferredColorScheme()`。所有颜色都走 `Palette`，按 `@Environment(\.colorScheme)` 取两套值：深色纯黑底 + 亮字，浅色近白底 + 近黑字；六个配色也各有 `darkTint` / `lightTint`，浅色模式用压暗版，否则白字在白底上等于没有。工程里原来那条会强制深色的 `INFOPLIST_KEY_UIUserInterfaceStyle = Dark` 已经删掉了，否则它会压过设置。

**横屏锁定**：Info.plist 只声明 `LandscapeLeft / LandscapeRight`（通过 `INFOPLIST_KEY_UISupportedInterfaceOrientations_*` 注入），竖着拿也不会转。iPad 上必须同时开 `UIRequiresFullScreen`，否则启动会报「必须支持所有方向」。

**防烧屏（`BurnInGuard`）**：刻意做得很轻，目标是「察觉不到但在动」。三条曲线都从当前时间算，不用计时器：位移是每 50 秒一次的伪随机游走，单轴最多 3pt，切换时前 2 秒线性过渡；缩放是 180 秒周期的 ±0.6% 呼吸；透明度是 150 秒周期的 0.955–1.0 余弦。三个量叠在 `ClockStage` 外面（`.scaleEffect` / `.offset` / `.opacity`），表盘本身不用改。设置里可以一键关掉。

**右上角入口**：`StandByRootView.topOverlay` 里是 `BatteryBadge` + `SettingsButton` 的 HStack，始终挂在最上层。控制条收起时按钮只降到 55% 透明度，而不是隐藏——不然挂机时想改设置还得先把控制条点出来。

**暗化**：控制条状态一变就叠一层纯黑 `opacity`，`allowsHitTesting(false)` 保证不挡点击。

**设置持久化**：`Config` 手写了 `init(from:)` 用 `decodeIfPresent`，以后加字段或降级版本都不会因为缺 key 丢配置。

## 5. 和原生 StandBy 的差距（重要）

| 项 | 原生 StandBy | 本 App |
| --- | --- | --- |
| 息屏后继续显示 | 支持（iPhone 14 Pro 及以上 AOD 硬件层） | **做不到**。第三方 App 进不了锁屏层，熄屏就是黑 |
| 系统锁屏时显示 | 是 | 否，必须前台 |
| 自动进入 | 横向 + 充电自动触发 | 需要手动打开 App；插电只用来提示 |
| 耗电 | 1Hz 刷新，极低 | 前台常亮 + 每秒刷新，明显更高 |
| 烧屏风险 | 系统做了位移与降亮 | 已做像素微移 + 暗化，但仍是软件级缓解 |
| 通知 / 小组件叠加 | 有 | 无 |

所以它的正确定位是：**床头钟 / 桌面钟 / 展示牌**——插电、横放、长亮，而不是替代系统 AOD。
真要接近原生，只有越狱 + 私有 API（`SBLockScreen` 那套）或者做「充电动画 + 引导式访问」的折中，两条路都有代价，不在这一版里。

## 6. 下一步可以加什么

1. **表盘扩展**：日历（今天还剩多少）、天气、照片、音乐正在播放、快捷指令面板。
2. **夜间自动化**：22:00 后自动切「夜红」并降亮到 10%，早上恢复（用 `TimelineView` 判断时间即可，不用后台任务）。
3. **手势**：左右滑切表盘、双击灭屏、长按进设置。
4. **多屏适配**：iPhone 竖放的小尺寸布局、iPad 全屏布局分开调。
5. **亮度自适应**：读环境光（`AVCaptureDevice` 前置）或按时段调 `UIScreen.brightness`。
6. **小组件 / Live Activity**：让锁屏也能看到时间进度（这是第三方能合法接近 AOD 的唯一路径）。
7. **翻页动画**：给 `FlipCard` 上半片加 `rotation3DEffect` 的翻落动画（现在只有静态切分 + 数字淡入）。

## 7. 常见问题

- **秒数不动**：检查是不是进了后台；`TimelineView` 在后台会暂停刷新，回前台自动恢复。
- **看不到防烧屏在动**：正常，参数是故意做到「看不出来」的（3pt / 0.6% / 4.5%）。要确认它真的在跑，隔几分钟截两张图叠在一起对比，或临时把 `BurnInGuard.maxOffset` 改成 30。
- **浅色模式为什么更烫**：OLED 上白底功耗远高于纯黑，浅色适合白天室内、短时间看；长期挂机建议深色，或者干脆用暗化把亮度压下去。
- **设置按钮在哪**：右上角齿轮，控制条收起后只是变淡（55%），随时可以点。
- **关掉常亮后屏幕还是会亮**：那是系统的「自动锁定」在起作用；如果想让屏幕彻底不灭，回到设置里把「长期显示不休眠」打开，并把系统自动锁定改成「永不」。
- **模拟器上电量显示 `--`**：正常，模拟器没有电池。真机才有值。
- **控制条一直不出现**：点屏幕任意位置；如果开了引导式访问，先退出再点。
- **字体想再调**：现在全部走系统 SF Pro（`.system(size:weight:)`）。要更细就把 `.thin` 换成 `.ultraLight`，要更像机械翻页钟就把翻页表盘的 `.semibold` 换成 `.bold`。改完不用碰 Info.plist。
- **图标想换**：改 `tools/make_icon.py` 里的颜色/角度，`python tools/make_icon.py` 重新生成。

---

预览页（Windows 也能看）：直接用浏览器打开 `preview/index.html`，点屏幕出控制条，可切表盘、配色、秒数、12/24 小时制；右上角齿轮能打开设置页 mock。也可以用参数直接跳到某个状态：

```
index.html?face=digital|flip|analog|world
          &theme=曜白|琥珀|夜红|薄荷|冰蓝|紫雾
          &mode=dark|light          # 深色 / 浅色
          &panel=1                  # 直接展开设置页
          &sec=0&h24=0              # 关秒 / 12 小时制
```
