//
//  WidgetCard.swift
//  ipdw
//
//  单张小组件卡片。纯平面填充 + 细描边，不用任何渐变。
//  字体统一 SF Pro 并加粗（.bold / .semibold / .monospacedDigit），贴合官方待机的观感。
//

import SwiftUI
import UIKit

struct WidgetCard: View {
    let slot: WidgetSlot
    let now: Date
    let config: Config
    var compact: Bool = false

    @Environment(\.colorScheme) private var scheme
    @ObservedObject private var weather = WeatherService.shared

    private var tint: Color { config.theme.tint(for: scheme) }
    private var accent: Color { Palette.calendarAccent(scheme) }
    private var primary: Color { Palette.primary(scheme) }
    private var valueSize: CGFloat { compact ? 34 : 46 }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // 指针 / 月历对齐官方：卡片里不放标题行
            if slot != .analog && slot != .month {
                HStack(spacing: 5) {
                    Image(systemName: slot.symbol)
                        .font(.system(size: 10, weight: .bold))
                    Text(slot.title)
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundStyle(tint.opacity(0.42))
            }

            Spacer(minLength: 0)

            content

            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 2)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private var content: some View {
        switch slot {
        case .analog:
            AnalogDial(now: now, handColor: primary, accent: accent)
        case .month:
            MonthGrid(now: now, textColor: primary, accent: accent)
        case .time:
            timeContent
        case .date:
            dateContent
        case .calendar:
            calendarContent
        case .weather:
            weatherContent
        case .battery:
            batteryContent
        case .photo:
            photoContent
        case .lyric:
            lyricContent
        }
    }

    // MARK: - 时间 / 日期 / 日历

    private var timeContent: some View {
        let snapshot = ClockFormat.snapshot(now, config: config)
        return VStack(alignment: .leading, spacing: 2) {
            Text(snapshot.clockText)
                .font(.system(size: valueSize + 8, weight: .semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .contentTransition(.numericText())
            Text("\(snapshot.weekdayText) · \(snapshot.dateText)")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint.opacity(0.45))
                .lineLimit(1)
        }
        .foregroundStyle(tint)
    }

    private var dateContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(monthTitle)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(tint.opacity(0.45))
            Text(dayNumber)
                .font(.system(size: valueSize + 18, weight: .semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.4)
            Text(weekdayTitle)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint.opacity(0.42))
        }
        .foregroundStyle(tint)
    }

    private var calendarContent: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(monthTitle) · \(weekdayTitle)")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint.opacity(0.45))

            Text(dayNumber)
                .font(.system(size: valueSize, weight: .semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .foregroundStyle(tint)

            progressBar(fraction: yearFraction)
                .frame(height: 3)

            Text("本年第 \(dayOfYear) 天")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(tint.opacity(0.35))
        }
    }

    // MARK: - 天气 / 电量 / 图片 / 歌词

    private var weatherContent: some View {
        let snapshot = weather.currentSnapshot(latitude: config.weatherLatitude,
                                               longitude: config.weatherLongitude)
        return VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: snapshot?.condition.symbol ?? "cloud.fill")
                    .font(.system(size: compact ? 17 : 21, weight: .semibold))
                    .foregroundStyle(tint.opacity(0.75))
                Text(snapshot?.temperatureText ?? (weather.isLoading ? "…" : "--°"))
                    .font(.system(size: valueSize, weight: .semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .foregroundStyle(tint)
            }

            Text(snapshot.map { "\($0.condition.text) · \($0.place)" } ?? "天气 · \(config.weatherPlace)")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint.opacity(0.50))
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(snapshot?.highLowText ?? (weather.errorText ?? "正在获取天气…"))
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(tint.opacity(0.32))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    private var batteryContent: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(percentText)
                .font(.system(size: valueSize, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(tint)

            progressBar(fraction: batteryFraction)
                .frame(height: 5)

            Text(batteryCaption)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(tint.opacity(0.35))
        }
    }

    private var photoContent: some View {
        Group {
            if let image = PhotoStore.load(config.photoName) {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "photo.badge.plus")
                        .font(.system(size: 22, weight: .medium))
                    Text("在设置里选一张照片")
                        .font(.system(size: 10, weight: .semibold))
                }
                .foregroundStyle(tint.opacity(0.35))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private var lyricContent: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(firstLyricLine)
                .font(.system(size: compact ? 15 : 20, weight: .semibold))
                .lineLimit(compact ? 2 : 3)
                .foregroundStyle(tint.opacity(0.86))
            Text("歌词模式里可看整段")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(tint.opacity(0.30))
        }
    }

    // MARK: - 小工具

    private func progressBar(fraction: Double) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(tint.opacity(0.14))
                Capsule()
                    .fill(tint.opacity(0.62))
                    .frame(width: max(0, min(1, fraction)) * geo.size.width)
            }
        }
    }

    private var monthTitle: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.setLocalizedDateFormatFromTemplate("MMMM")
        return formatter.string(from: now)
    }

    private var weekdayTitle: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.setLocalizedDateFormatFromTemplate("EEEE")
        return formatter.string(from: now)
    }

    private var dayNumber: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "d"
        return formatter.string(from: now)
    }

    private var dayOfYear: Int {
        Calendar.current.ordinality(of: .day, in: .year, for: now) ?? 0
    }

    private var yearFraction: Double {
        let days = Calendar.current.range(of: .day, in: .year, for: now)?.count ?? 365
        return Double(dayOfYear) / Double(max(days, 1))
    }

    private var percentText: String {
        let level = UIDevice.current.batteryLevel
        guard level >= 0 else { return "--%" }
        return "\(Int((level * 100).rounded()))%"
    }

    private var batteryFraction: Double {
        let level = UIDevice.current.batteryLevel
        return level >= 0 ? Double(level) : 0
    }

    private var batteryCaption: String {
        switch UIDevice.current.batteryState {
        case .charging:  return "正在充电"
        case .full:      return "已充满"
        case .unplugged: return "使用电池"
        default:         return "电量未知"
        }
    }

    private var firstLyricLine: String {
        let lines = LyricsParser.parse(config.lyrics)
        return lines.first?.text ?? "还没填歌词"
    }
}

// MARK: - 指针表盘小组件

/// 官方待机同款：虚线刻度环 + 1–12 数字 + 白针 + 主题色秒针
private struct AnalogDial: View {
    let now: Date
    let handColor: Color
    let accent: Color

    var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = side / 2 - 2

            // 60 格刻度：整点粗一点
            for index in 0..<60 {
                let angle = Double(index) / 60 * 2 * .pi - .pi / 2
                let major = index % 5 == 0
                let inner = radius * (major ? 0.82 : 0.90)
                var tick = Path()
                tick.move(to: point(center, angle, inner))
                tick.addLine(to: point(center, angle, radius))
                context.stroke(
                    tick,
                    with: .color(handColor.opacity(major ? 0.55 : 0.26)),
                    style: StrokeStyle(lineWidth: major ? 2.2 : 1.2, lineCap: .round)
                )
            }

            // 1–12 数字
            let numberSize = side * 0.095
            for hour in 1...12 {
                let angle = Double(hour) / 12 * 2 * .pi - .pi / 2
                let position = point(center, angle, radius * 0.70)
                let label = Text("\(hour)")
                    .font(.system(size: numberSize, weight: .bold))
                    .foregroundStyle(handColor.opacity(0.92))
                context.draw(context.resolve(label), at: position, anchor: .center)
            }

            // 指针
            let components = Calendar.current.dateComponents([.hour, .minute, .second], from: now)
            let hour = Double(components.hour ?? 0)
            let minute = Double(components.minute ?? 0)
            let second = Double(components.second ?? 0)

            let hourAngle = (hour.truncatingRemainder(dividingBy: 12) + minute / 60) / 12 * 2 * .pi - .pi / 2
            let minuteAngle = (minute + second / 60) / 60 * 2 * .pi - .pi / 2
            let secondAngle = second / 60 * 2 * .pi - .pi / 2

            stroke(context, center: center, angle: hourAngle,
                   from: radius * 0.08, to: radius * 0.50,
                   color: handColor, width: radius * 0.085)
            stroke(context, center: center, angle: minuteAngle,
                   from: radius * 0.10, to: radius * 0.78,
                   color: handColor, width: radius * 0.065)
            stroke(context, center: center, angle: secondAngle,
                   from: -radius * 0.14, to: radius * 0.86,
                   color: accent, width: max(1.6, radius * 0.018))

            // 中心点
            let dot = CGRect(x: center.x - radius * 0.045, y: center.y - radius * 0.045,
                             width: radius * 0.09, height: radius * 0.09)
            context.fill(Path(ellipseIn: dot), with: .color(accent))
        }
    }

    private func point(_ center: CGPoint, _ angle: Double, _ distance: CGFloat) -> CGPoint {
        CGPoint(x: center.x + CGFloat(cos(angle)) * distance,
                y: center.y + CGFloat(sin(angle)) * distance)
    }

    private func stroke(_ context: GraphicsContext,
                        center: CGPoint,
                        angle: Double,
                        from: CGFloat,
                        to: CGFloat,
                        color: Color,
                        width: CGFloat) {
        var path = Path()
        path.move(to: point(center, angle, from))
        path.addLine(to: point(center, angle, to))
        context.stroke(path, with: .color(color),
                       style: StrokeStyle(lineWidth: width, lineCap: .round))
    }
}

// MARK: - 月历小组件

/// 官方待机同款：英文月份 + S M T W T F S 表头 + 今天红圈的月视图
private struct MonthGrid: View {
    let now: Date
    let textColor: Color
    let accent: Color

    private let weekdaySymbols = ["S", "M", "T", "W", "T", "F", "S"]

    private var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = 1   // 周日起，和官方一致
        return cal
    }

    private var monthLabel: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "LLLL"
        return formatter.string(from: now).uppercased()
    }

    private var firstWeekdayOffset: Int {
        let comps = calendar.dateComponents([.year, .month], from: now)
        guard let first = calendar.date(from: comps) else { return 0 }
        return calendar.component(.weekday, from: first) - 1
    }

    private var dayCount: Int {
        calendar.range(of: .day, in: .month, for: now)?.count ?? 30
    }

    private var today: Int {
        calendar.component(.day, from: now)
    }

    private var cells: [Int?] {
        Array(repeating: nil, count: firstWeekdayOffset) + (1...dayCount).map { Optional($0) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(monthLabel)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(accent)
                .padding(.bottom, 10)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7),
                      spacing: 7) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(textColor.opacity(0.45))
                        .frame(maxWidth: .infinity)
                }

                ForEach(Array(cells.enumerated()), id: \.offset) { _, day in
                    if let day {
                        Text("\(day)")
                            .font(.system(size: 13, weight: day == today ? .bold : .semibold))
                            .monospacedDigit()
                            .foregroundStyle(day == today ? Color.white : textColor.opacity(0.86))
                            .frame(width: 22, height: 22)
                            .background {
                                if day == today {
                                    Circle().fill(accent)
                                }
                            }
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("")
                            .frame(width: 22, height: 22)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        HStack(spacing: 14) {
            WidgetCard(slot: .analog, now: Date(), config: Config())
            WidgetCard(slot: .month, now: Date(), config: Config())
        }
        .frame(height: 260)
        .padding(20)
    }
    .preferredColorScheme(.dark)
}
