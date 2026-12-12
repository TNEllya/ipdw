//
//  Config.swift
//  ipdw
//
//  待机显示的全部可持久化设置，以及浅色 / 深色两套取色规则。
//

import SwiftUI

/// 表盘样式
enum ClockFace: String, Codable, CaseIterable, Identifiable {
    case digital
    case flip
    case analog
    case world

    var id: String { rawValue }

    var title: String {
        switch self {
        case .digital: return "数字"
        case .flip:    return "翻页"
        case .analog:  return "指针"
        case .world:   return "世界"
        }
    }

    var symbol: String {
        switch self {
        case .digital: return "textformat.123"
        case .flip:    return "rectangle.split.2x1"
        case .analog:  return "clock"
        case .world:   return "globe"
        }
    }
}

/// 外观模式：浅色 / 深色 / 跟随系统
enum Appearance: String, Codable, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "跟随系统"
        case .light:  return "浅色"
        case .dark:   return "深色"
        }
    }

    /// nil 表示交给系统（SwiftUI 会跟随系统设置与日落切换）
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

/// 配色主题。深色下是高亮色，浅色下压暗成同色系深色，避免在近白背景上糊成一片。
enum ClockTheme: String, Codable, CaseIterable, Identifiable {
    case classic
    case amber
    case ruby
    case mint
    case ice
    case violet

    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic: return "曜白"
        case .amber:   return "琥珀"
        case .ruby:    return "夜红"
        case .mint:    return "薄荷"
        case .ice:     return "冰蓝"
        case .violet:  return "紫雾"
        }
    }

    /// 深色模式下的显示色
    var darkTint: Color {
        switch self {
        case .classic: return Color(white: 0.97)
        case .amber:   return Color(red: 1.00, green: 0.72, blue: 0.30)
        case .ruby:    return Color(red: 1.00, green: 0.31, blue: 0.26)
        case .mint:    return Color(red: 0.55, green: 1.00, blue: 0.82)
        case .ice:     return Color(red: 0.62, green: 0.86, blue: 1.00)
        case .violet:  return Color(red: 0.78, green: 0.68, blue: 1.00)
        }
    }

    /// 浅色模式下的显示色（同色系压暗，对比度足够）
    var lightTint: Color {
        switch self {
        case .classic: return Color(white: 0.10)
        case .amber:   return Color(red: 0.72, green: 0.42, blue: 0.00)
        case .ruby:    return Color(red: 0.76, green: 0.11, blue: 0.12)
        case .mint:    return Color(red: 0.00, green: 0.45, blue: 0.34)
        case .ice:     return Color(red: 0.06, green: 0.34, blue: 0.58)
        case .violet:  return Color(red: 0.34, green: 0.19, blue: 0.63)
        }
    }

    func tint(for scheme: ColorScheme) -> Color {
        scheme == .light ? lightTint : darkTint
    }
}

/// 全局取色：背景与界面元素的浅 / 深两套基准色
enum Palette {
    /// 待机背景：深色纯黑（OLED 省电），浅色近白
    static func background(_ scheme: ColorScheme) -> Color {
        scheme == .light ? Color(white: 0.975) : Color.black
    }

    /// 主前景色（图标、提示文字）
    static func primary(_ scheme: ColorScheme) -> Color {
        scheme == .light ? Color(white: 0.08) : Color(white: 0.99)
    }

    /// 控制条 / 按钮底色
    static func chromeFill(_ scheme: ColorScheme) -> Color {
        scheme == .light ? Color(white: 0.90) : Color(white: 0.09)
    }

    /// 淡描边
    static func hairline(_ scheme: ColorScheme) -> Color {
        scheme == .light ? Color.black.opacity(0.10) : Color.white.opacity(0.10)
    }

    /// 月历 / 秒针的强调色。跟官方一致用红，深色下亮一点，浅色下压暗。
    static func calendarAccent(_ scheme: ColorScheme) -> Color {
        scheme == .light
            ? Color(red: 0.82, green: 0.10, blue: 0.10)
            : Color(red: 1.00, green: 0.27, blue: 0.23)
    }
}

/// 用户设置
struct Config: Codable, Equatable {
    var face: ClockFace = .digital
    var theme: ClockTheme = .classic
    var appearance: Appearance = .dark

    var showSeconds: Bool = true
    var use24Hour: Bool = true
    var showDate: Bool = true
    var showWeekday: Bool = true
    var showBattery: Bool = true

    /// 长期显示不休眠：前台常亮、不自动熄屏
    var keepAwake: Bool = true

    /// 隐藏控制条后叠加的暗化强度
    var dimOpacity: Double = 0.32

    /// OLED 防烧屏：极轻微的位移 / 缩放 / 亮度呼吸
    var oledGuard: Bool = true

    /// 表盘整体缩放
    var scale: Double = 1.0

    /// 世界时钟里显示的时区（最多 4 个）
    var worldCities: [String] = ["Europe/London", "America/New_York", "Asia/Tokyo"]

    /// 当前停在哪个页面（左右滑）
    var page: PageKind = .clock

    /// 小组件页左右两栏各自停在第几个组件
    var widgetLeft: Int = 0
    var widgetRight: Int = 0

    /// 照片页 / 图片小组件用的文件名（存在 Application Support）
    var photoName: String? = nil

    /// 歌词原文（LRC 或纯文本），作为系统播放器匹配不到歌词时的兜底
    var lyrics: String = ""

    /// 歌词页跟随系统「音乐」App（Apple Music）的播放进度
    var lyricsFollow: Bool = true

    /// 天气位置：Open-Meteo geocoding 的结果
    var weatherPlace: String = "北京"
    var weatherLatitude: Double = 39.9042
    var weatherLongitude: Double = 116.4074

    /// 天气刷新的依赖键，位置一变就取消旧请求、重新拉取
    var weatherKey: String {
        "\(weatherPlace)|\(weatherLatitude)|\(weatherLongitude)"
    }

    /// 顶部通知横幅
    var showBanners: Bool = true

    /// 底部页码点
    var showPageDots: Bool = true

    init() {}

    enum CodingKeys: String, CodingKey {
        case face, theme, appearance
        case showSeconds, use24Hour, showDate, showWeekday, showBattery
        case keepAwake, dimOpacity, oledGuard, scale, worldCities
        case page, widgetLeft, widgetRight, photoName, lyrics, lyricsFollow
        case weatherPlace, weatherLatitude, weatherLongitude
        case showBanners, showPageDots
        /// v0.5 及更早版本的天气文字字段，仅出现在旧存档里，读取时忽略
        case weatherText
        /// v0.2 及更早版本的字段名，仅用于兼容读取
        case pixelShift
    }

    /// 容错解码：以后加字段或回滚版本都不会因为缺 key 而丢设置
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let fallback = Config()

        face = try c.decodeIfPresent(ClockFace.self, forKey: .face) ?? fallback.face
        theme = try c.decodeIfPresent(ClockTheme.self, forKey: .theme) ?? fallback.theme
        appearance = try c.decodeIfPresent(Appearance.self, forKey: .appearance) ?? fallback.appearance
        showSeconds = try c.decodeIfPresent(Bool.self, forKey: .showSeconds) ?? fallback.showSeconds
        use24Hour = try c.decodeIfPresent(Bool.self, forKey: .use24Hour) ?? fallback.use24Hour
        showDate = try c.decodeIfPresent(Bool.self, forKey: .showDate) ?? fallback.showDate
        showWeekday = try c.decodeIfPresent(Bool.self, forKey: .showWeekday) ?? fallback.showWeekday
        showBattery = try c.decodeIfPresent(Bool.self, forKey: .showBattery) ?? fallback.showBattery
        keepAwake = try c.decodeIfPresent(Bool.self, forKey: .keepAwake) ?? fallback.keepAwake
        dimOpacity = try c.decodeIfPresent(Double.self, forKey: .dimOpacity) ?? fallback.dimOpacity
        scale = try c.decodeIfPresent(Double.self, forKey: .scale) ?? fallback.scale
        worldCities = try c.decodeIfPresent([String].self, forKey: .worldCities) ?? fallback.worldCities

        // 新字段优先，旧键 pixelShift 作为回退
        oledGuard = try c.decodeIfPresent(Bool.self, forKey: .oledGuard)
            ?? c.decodeIfPresent(Bool.self, forKey: .pixelShift)
            ?? fallback.oledGuard

        page = try c.decodeIfPresent(PageKind.self, forKey: .page) ?? fallback.page
        widgetLeft = try c.decodeIfPresent(Int.self, forKey: .widgetLeft) ?? fallback.widgetLeft
        widgetRight = try c.decodeIfPresent(Int.self, forKey: .widgetRight) ?? fallback.widgetRight
        photoName = try c.decodeIfPresent(String.self, forKey: .photoName) ?? fallback.photoName
        lyrics = try c.decodeIfPresent(String.self, forKey: .lyrics) ?? fallback.lyrics
        lyricsFollow = try c.decodeIfPresent(Bool.self, forKey: .lyricsFollow) ?? fallback.lyricsFollow
        weatherPlace = try c.decodeIfPresent(String.self, forKey: .weatherPlace) ?? fallback.weatherPlace
        weatherLatitude = try c.decodeIfPresent(Double.self, forKey: .weatherLatitude) ?? fallback.weatherLatitude
        weatherLongitude = try c.decodeIfPresent(Double.self, forKey: .weatherLongitude) ?? fallback.weatherLongitude
        showBanners = try c.decodeIfPresent(Bool.self, forKey: .showBanners) ?? fallback.showBanners
        showPageDots = try c.decodeIfPresent(Bool.self, forKey: .showPageDots) ?? fallback.showPageDots
    }

    // 自定义 init(from:) 会挡住 Decodable 合成，Encodable 也一并手写，
    // 否则 CodingKeys 里多出来的 pixelShift 会让合成失败（type does not conform to Encodable）。
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(face, forKey: .face)
        try c.encode(theme, forKey: .theme)
        try c.encode(appearance, forKey: .appearance)
        try c.encode(showSeconds, forKey: .showSeconds)
        try c.encode(use24Hour, forKey: .use24Hour)
        try c.encode(showDate, forKey: .showDate)
        try c.encode(showWeekday, forKey: .showWeekday)
        try c.encode(showBattery, forKey: .showBattery)
        try c.encode(keepAwake, forKey: .keepAwake)
        try c.encode(dimOpacity, forKey: .dimOpacity)
        try c.encode(oledGuard, forKey: .oledGuard)
        try c.encode(scale, forKey: .scale)
        try c.encode(worldCities, forKey: .worldCities)
        try c.encode(page, forKey: .page)
        try c.encode(widgetLeft, forKey: .widgetLeft)
        try c.encode(widgetRight, forKey: .widgetRight)
        try c.encodeIfPresent(photoName, forKey: .photoName)
        try c.encode(lyrics, forKey: .lyrics)
        try c.encode(lyricsFollow, forKey: .lyricsFollow)
        try c.encode(weatherPlace, forKey: .weatherPlace)
        try c.encode(weatherLatitude, forKey: .weatherLatitude)
        try c.encode(weatherLongitude, forKey: .weatherLongitude)
        try c.encode(showBanners, forKey: .showBanners)
        try c.encode(showPageDots, forKey: .showPageDots)
    }
}
