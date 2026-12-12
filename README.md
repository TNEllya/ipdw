# ipdw · iOS 待机显示（StandBy 复刻）

自己写一个横向放置、插着电就能当时钟用的待机显示 App。第一版先把「时间」做扎实：数字、翻页、指针、世界时钟四种表盘，配色可换，秒数/24 小时制可切，控制条点一下出、6 秒自动收起，收起后自动暗化并做像素微移防烧屏。右上角常驻一个设置按钮，可切浅色/深色/跟随系统，可关掉「长期显示不休眠」，可单独开关 OLED 防烧屏。

v0.5 起它不只是时钟：**左右滑**在「时钟 / 小组件 / 照片 / 歌词」四页之间切换，**上下滑**在小组件页里换排列（时间 + 日历、天气 + 时间、单一图片、日期 + 电量 + 歌词），照片页用系统相册选择器选图；天气接 Open-Meteo 实时数据，歌词页直接跟随 iOS 自带「音乐」App 的播放进度并从 LRCLIB 自动匹配 LRC；顶部还能弹通知 / 信息横幅。翻页、切排列、点按钮都有弹簧动画与触感反馈，配合 `CADisableMinimumFrameDurationOnPhone` 在 ProMotion 屏上跑满 120Hz。

原生待机显示（StandBy）只能在系统锁屏层里跑，第三方 App 拿不到那一层，所以这里的做法是**「前台常亮待机」**：App 在前台时不自动熄屏、隐藏状态栏与小白条、只支持横屏、纯黑底省电。差别和真实限制见下面第 5 节，别指望它能像系统那样息屏后还亮着。

---

## 1. 当前版本能做到什么（v0.5 开发中）

| 能力 | 说明 |
| --- | --- |
| 数字表盘 | 超细字重超大字号，秒单独小字，12/24 小时制，日期 + 星期；数字变化有 `numericText` 过渡 |
| 翻页表盘 | 上下两半卡片 + 中缝，模仿实体翻页钟；秒可单独显示 |
| 指针表盘 | Canvas 手绘表圈、60 格刻度、时分秒三针，跟随设备时区 |
| 世界时钟 | 左侧本地时间，右侧最多 4 个城市（设置里勾选） |
| 四页分页 | 左右滑：时钟 / 小组件 / 照片 / 歌词，底部页码点，切页有弹簧 + 触感 |
| 小组件 | 两栏各自独立上下滑（左栏 7 个、右栏 7 个组件，默认 指针 + 月历）；**无卡片背景**，组件直接浮在背景上；字体 SF Pro 加粗 |
| 照片页 | 系统相册选择器选图（不要权限），角落叠时间，图片本地保存 |
| 歌词页 | 跟随 iOS 自带「音乐」App（Apple Music）的歌曲 / 歌手 / 时长 / 进度，按曲目从 LRCLIB 自动匹配 LRC；匹配不到退回手填歌词与自带时钟；当前行放大高亮、自动滚动，可上一首 / 播放暂停 / 下一首 |
| 天气 | Open-Meteo 实时温度、天气码、当日高低温；设置里搜城市切换，缓存到本地，前台每 15 分钟刷新 |
| 通知横幅 | 顶部下坠式横幅，4.5 秒自动收起，点上滑或点击关闭；系统通知在前台转成自绘横幅 |
| 配色 | 曜白 / 琥珀 / 夜红 / 薄荷 / 冰蓝 / 紫雾，每种都有深色、浅色两套色值 |
| 外观 | 跟随系统 / 浅色 / 深色（`preferredColorScheme`），设置里即时切换 |
| 设置入口 | 右上角齿轮图标常驻，收起控制条后只是变淡，随时点得到 |
| 常亮开关 | 「长期显示不休眠」可单独关掉；关掉后交给系统自动锁定 |
| 待机形态 | 只设计横屏（iPhone + iPad 共用比例布局）、隐藏状态栏与 Home 指示条、纯平面背景 |
| 暗化 | 控制条收起后叠加可调暗化层（0–85%） |
| 防烧屏 | 每 50 秒位移 ≤3pt + 0.6% 缩放呼吸 + 4.5% 亮度呼吸，可一键开关 |
| 动画 | 全部 spring（`response 0.36–0.46`），按钮按下回弹，翻页/切排列带触感；已关掉 60Hz 帧率下限 |
| 电量 | 右上角电量胶囊，充电时显示闪电，模拟器上显示 `--` |
| 字体 | 全部使用 Apple 系统字体 SF Pro（`.system(size:weight:)`），数字启用等宽数位 |
| 设置 | JSON 存 `UserDefaults`，容错解码，改动即时落盘 |

## 2. 目录结构

```
ipdw/
├─ ipdw.xcodeproj/            # Xcode 16 工程（文件系统同步组，加文件不用改工程）
├─ Info.plist                 # CADisableMinimumFrameDurationOnPhone + NSAppleMusicUsageDescription（见第 4 节）
├─ project.yml                # XcodeGen 备用工程描述（Xcode 15 及更早用这个）
├─ ipdw/
│  ├─ ipdwApp.swift           # @main，注入 Store 与横幅中心，安装通知桥
│  ├─ Model/
│  │  ├─ Config.swift         # Appearance / ClockFace / ClockTheme / Palette / Config（Codable）
│  │  ├─ PageKind.swift       # PageKind / WidgetSlot / WidgetStack（四套预设排列）
│  │  ├─ SettingsStore.swift  # ObservableObject + UserDefaults 持久化
│  │  ├─ PowerMonitor.swift   # 电量与充电状态
│  │  ├─ ClockFormat.swift    # 时间 → 文本（跟随时区/语言）
│  │  ├─ CityCatalog.swift    # 世界时钟城市表（IANA 时区）
│  │  ├─ PhotoStore.swift     # 照片文件读写（Application Support）
│  │  ├─ Lyrics.swift         # LRC 解析 + 歌词播放时钟
│  │  ├─ LyricsProvider.swift # LRCLIB 自动匹配（/api/get → /api/search）
│  │  ├─ WeatherService.swift # Open-Meteo 天气 + 城市搜索 + 本地缓存
│  │  ├─ NowPlaying.swift     # 系统「音乐」App 播放状态（MPMusicPlayerController）
│  │  └─ BannerCenter.swift   # 通知队列 + UNUserNotificationCenter 前台桥
│  ├─ Support/
│  │  ├─ ScreenKeeper.swift   # 禁熄屏 / 屏幕亮度
│  │  ├─ BurnInGuard.swift    # OLED 防烧屏：位移 / 缩放 / 亮度呼吸曲线
│  │  ├─ AxisArbiter.swift    # 水平 / 纵向手势轴仲裁（一次手势只锁一个方向）
│  │  └─ Haptics.swift        # 轻/中/选择三种触感
│  ├─ Views/
│  │  ├─ StandByRootView.swift   # 主界面：图层顺序、右上角入口、控制条、暗化、横幅
│  │  ├─ StandByPager.swift      # 水平四页（自写 HorizontalPager + 方向锁）
│  │  ├─ HorizontalPager.swift   # 纯 SwiftUI 水平分页（无 UIScrollView 速度预测）
│  │  ├─ BurnInLayer.swift       # 防烧屏包装层（只作用于当前页）
│  │  ├─ ClockPage.swift         # 时钟页（自带 1 秒时间线）
│  │  ├─ ClockStage.swift        # 表盘分发 + 统一内边距
│  │  ├─ DigitalClockView.swift
│  │  ├─ FlipClockView.swift
│  │  ├─ AnalogClockView.swift
│  │  ├─ WorldClockView.swift
│  │  ├─ WidgetsPage.swift       # 小组件页 + 排列切换
│  │  ├─ VerticalPager.swift     # 上下滑分页容器
│  │  ├─ WidgetCard.swift        # 单张小组件（时间/日期/日历/天气/电量/图片/歌词）
│  │  ├─ PhotoPage.swift         # 照片页 + PhotosPicker
│  │  ├─ LyricsPage.swift        # 歌词页（高亮 + 自动滚动 + 进度）
│  │  ├─ BannerOverlay.swift     # 顶部通知横幅
│  │  ├─ PageDots.swift          # 底部页码点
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

**分页与手势**：横向分页不再用 `TabView(.page)`。系统那套底层是 UIScrollView，会按滑动速度预测落点，纵滑时手指的一点点横向抖动就能把它带翻页；内层 SwiftUI 手势拦不住它。现在换成自写的 `HorizontalPager`：纯 SwiftUI `DragGesture`，翻页阈值是页宽的 22%（或预测位移过阈值），边缘有 0.28 橡皮筋。关键是 `AxisArbiter`——水平分页与小组件页两条纵向分页共用同一个实例，而且两个方向的判定门槛故意不对称：纵向 6pt 就锁、横向要 12pt 且横向位移至少是纵向的 1.45 倍才锁；纵滑时那几 pt 横向抖动根本到不了翻页门槛，锁定后另一轴完全不动。接近 45° 的斜滑如果前 24pt 都没判出方向，会按较大的一边兜底，避免整段手势没反应。手势结束或 0.6 秒没有新事件自动复位。纵向阈值仍是页高的 16%，切换用 `spring(response: 0.44, dampingFraction: 0.86)` 并带 `UISelectionFeedbackGenerator`。

**动画与帧率**：所有过渡统一 spring（0.36–0.46 秒），数字用 `.contentTransition(.numericText())`，按钮走 `PressableIconStyle`（按下 0.86 缩放）/`ChromePressStyle`（0.94 缩放）。要跑满 ProMotion 的 120Hz 必须有 `CADisableMinimumFrameDurationOnPhone = true` —— 这个键**不在** `INFOPLIST_KEY_*` 的白名单里，写成构建设置是无效的（build-6 就踩了这个坑：plist 里根本没有这个键）。所以仓库根目录放了一个 `Info.plist`，现在里面有两个键：`CADisableMinimumFrameDurationOnPhone` 与 `NSAppleMusicUsageDescription`（读取「音乐」App 当前歌曲 / 歌手 / 进度，用于同步歌词）。工程里 `GENERATE_INFOPLIST_FILE = YES` + `INFOPLIST_FILE = Info.plist`，Xcode 会把文件内容与生成的键合并。注意它**必须放在 `ipdw/` 同步目录之外**，否则会被当成资源复制、和生成的 Info.plist 抢同一个产物（build-7 的失败原因）。

**小组件**：`WidgetColumn` 定义左右两栏各自的组件序列（左：指针/时间/日期/日历/天气/电量/歌词；右：月历/日历/天气/图片/歌词/电量/时间）。两栏是**两个独立的 `VerticalPager`**，按住哪半边上下滑就只切哪一栏，索引分别存在 `Config.widgetLeft` / `widgetRight`；每栏底部有自己的一排小点。卡片本身**没有背景和描边**，组件直接浮在黑色背景上（官方待机就是这样）。默认左栏是 `AnalogDial`（Canvas：60 格刻度 + 1–12 数字 + 白时分针 + 红秒针），右栏是 `MonthGrid`（红色英文月份 + `S M T W T F S` + 今天红圈，`Calendar.firstWeekday = 1`）；这两张卡不显示标题行。字号随栏宽自适应，文字统一 `.bold`/`.semibold`。红圈与秒针共用 `Palette.calendarAccent(_:)`（深色 `1.00/0.27/0.23`，浅色 `0.82/0.10/0.10`）。

**天气**：`WeatherService` 请求 Open-Meteo 的 `/v1/forecast`（`current=temperature_2m,weather_code,is_day` + 当日高低温），城市搜索走 `geocoding-api.open-meteo.com/v1/search`。免费、无需 API Key；结果编码进 UserDefaults，换城市时旧快照不会串台（经纬度差 < 0.05 才认），断网保留上一次数据。`StandByRootView` 用 `.task(id: config.weatherKey)` 驱动，进入先刷一次，之后每 15 分钟一次；设置页也能手动刷新。

**歌词**：`NowPlayingService` 用 `MPMusicPlayerController.systemMusicPlayer` 读「音乐」App 的 `nowPlayingItem` / `currentPlaybackTime` / `playbackState`，歌词页可见时用 0.5 秒 Timer 插值进度、每 2 秒和系统对表，并监听两条播放通知；离开歌词页会停掉 Timer，控制按钮直接 `play/pause/skip`。`LyricsProvider` 在曲目变化时请求 LRCLIB：先 `/api/get`（track_name + artist_name + album_name + duration），404 再 `/api/search` 挑时长最接近且有 `syncedLyrics` 的记录，请求带 `User-Agent` 标识客户端；结果按 `title|artist|秒数` 缓存。`LyricsParser` 支持 `[mm:ss]`、`[mm:ss.xx]`、`[mm:ss.xxx]` 与一行多个时间戳；纯文本按歌曲时长均分。当前行靠 `scrollTo(id, anchor: .center)` 弹簧滚动。只有 Apple Music 走 systemMusicPlayer，Spotify / 网易云读不到；未授权、没在播歌或 LRCLIB 未收录时退回手填歌词与自带时钟。

**通知横幅**：`BannerCenter` 是一个队列（最多 3 条，插入用 spring + 位移过渡），4.5 秒后自动 `dismiss`；`BannerOverlay` 负责绘制，`BannerRow` 支持上滑（阈值 -22pt）与点击关闭。系统通知走 `NotificationBridge`：设成 `UNUserNotificationCenter.delegate`，`willPresent` 里回调 `completionHandler([])` 抑制系统横幅，改成塞进我们自己的队列。设置里的「演示」按钮会真发一条本地通知（授权被拒就直接退回应用内横幅，保证能看到效果）。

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
| 通知 / 小组件叠加 | 有 | 部分：通知横幅是本 App 自己的通知 + 应用内消息；系统小组件仍是原生 WidgetKit 那套（本 App 未做） |

所以它的正确定位是：**床头钟 / 桌面钟 / 展示牌**——插电、横放、长亮，而不是替代系统 AOD。
真要接近原生，只有越狱 + 私有 API（`SBLockScreen` 那套）或者做「充电动画 + 引导式访问」的折中，两条路都有代价，不在这一版里。

## 6. 下一步可以加什么

1. **表盘扩展**：日历（今天还剩多少）、快捷指令面板、更多天气指标（降水概率 / 空气质量）。
2. **夜间自动化**：22:00 后自动切「夜红」并降亮到 10%，早上恢复（用 `TimelineView` 判断时间即可，不用后台任务）。
3. **手势**：左右滑切表盘、双击灭屏、长按进设置。
4. **多屏适配**：iPhone 竖放的小尺寸布局、iPad 全屏布局分开调。
5. **亮度自适应**：读环境光（`AVCaptureDevice` 前置）或按时段调 `UIScreen.brightness`。
6. **小组件 / Live Activity**：让锁屏也能看到时间进度（这是第三方能合法接近 AOD 的唯一路径）。
7. **翻页动画**：给 `FlipCard` 上半片加 `rotation3DEffect` 的翻落动画（现在只有静态切分 + 数字淡入）。

## 7. 常见问题

- **秒数不动**：检查是不是进了后台；`TimelineView` 在后台会暂停刷新，回前台自动恢复。
- **横幅为什么收不到微信 / 短信**：iOS 不允许第三方 App 读取其他 App 的通知与信息。横幅能吃的是「本 App 自己的本地通知」以及任何模块调用 `BannerCenter.push()` 的消息；想接微信只能等系统开放，或用「快捷指令 + 通知」的折中。
- **读不到网易云 / Spotify 的歌名**：iOS 只允许通过 `MPMusicPlayerController.systemMusicPlayer` 读自带「音乐」App（Apple Music）的播放状态；第三方播放器不经过这个接口。歌词页因此只对 Apple Music 自动跟随，其它情况退回手填 LRC + 自带时钟。
- **天气不动 / 显示旧数据**：先确认网络能访问 `api.open-meteo.com`；设置 → 天气里点「刷新天气」。换城市后卡片只认新经纬度的快照，旧城市的数据不会顶上来；断网时会显示「更新失败 · 显示 HH:mm 的数据」。
- **歌词一直显示未授权**：首次进歌词页会弹媒体库权限；拒绝后去「设置 → 隐私与安全性 → 媒体与 Apple Music」打开。只支持 Apple Music，且需要先在「音乐」App 里播放一首歌。
- **怎么换小组件排列**：在小组件页上下滑；也可以设置 → 小组件 → 排列，直接选下次进入时停在哪一套。
- **照片存哪了**：`Application Support/ipdw-photos/`，只保留最新一张，删 App 即清空，不会上传。
- **怎么确认真跑在 120Hz**：真机（Pro 系列）打开「开发者 → 图形 HUD」或看 Xcode 的 Core Animation FPS；普通屏就是 60Hz，逻辑帧率一致。
- **看不到防烧屏在动**：正常，参数是故意做到「看不出来」的（3pt / 0.6% / 4.5%）。要确认它真的在跑，隔几分钟截两张图叠在一起对比，或临时把 `BurnInGuard.maxOffset` 改成 30。
- **浅色模式为什么更烫**：OLED 上白底功耗远高于纯黑，浅色适合白天室内、短时间看；长期挂机建议深色，或者干脆用暗化把亮度压下去。
- **设置按钮在哪**：右上角齿轮，控制条收起后只是变淡（55%），随时可以点。
- **关掉常亮后屏幕还是会亮**：那是系统的「自动锁定」在起作用；如果想让屏幕彻底不灭，回到设置里把「长期显示不休眠」打开，并把系统自动锁定改成「永不」。
- **模拟器上电量显示 `--`**：正常，模拟器没有电池。真机才有值。
- **控制条一直不出现**：点屏幕任意位置；如果开了引导式访问，先退出再点。
- **字体想再调**：现在全部走系统 SF Pro（`.system(size:weight:)`）。要更细就把 `.thin` 换成 `.ultraLight`，要更像机械翻页钟就把翻页表盘的 `.semibold` 换成 `.bold`。改完不用碰 Info.plist。
- **图标想换**：改 `tools/make_icon.py` 里的颜色/角度，`python tools/make_icon.py` 重新生成。

---

预览页（Windows 也能看）：直接用浏览器打开 `preview/index.html`，点屏幕出控制条，可切表盘、配色、秒数、12/24 小时制；右上角齿轮能打开设置页 mock。天气与歌词在预览里是静态示意，真实数据由 App 联网获取。也可以用参数直接跳到某个状态：

```
index.html?face=digital|flip|analog|world
          &page=clock|widgets|photo|lyrics   # 四页
          &left=0..6&right=0..6              # 小组件左右栏各停在哪一个
          &banner=1|msg                      # 顶部横幅（通知 / 信息）
          &theme=曜白|琥珀|夜红|薄荷|冰蓝|紫雾
          &mode=dark|light                   # 深色 / 浅色
          &panel=1                           # 直接展开设置页
          &sec=0&h24=0                       # 关秒 / 12 小时制
          &anim=0                            # 关掉横幅入场动画（截图用）
```
