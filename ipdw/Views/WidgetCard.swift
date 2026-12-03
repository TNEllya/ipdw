//
//  WidgetCard.swift
//  ipdw
//
//  单张小组件卡片。纯平面填充 + 细描边，不用任何渐变。
//

import SwiftUI
import UIKit

struct WidgetCard: View {
    let slot: WidgetSlot
    let now: Date
    let config: Config
    var compact: Bool = false

    @Environment(\.colorScheme) private var scheme

    private var tint: Color { config.theme.tint(for: scheme) }
    private var valueSize: CGFloat { compact ? 34 : 48 }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Image(systemName: slot.symbol)
                    .font(.system(size: 10, weight: .semibold))
                Text(slot.title)
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(tint.opacity(0.45))

            Spacer(minLength: 0)

            content

            Spacer(minLength: 0)
        }
        .padding(compact ? 14 : 18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(
            Palette.chromeFill(scheme),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Palette.hairline(scheme), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var content: some View {
        switch slot {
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

    // MARK: - 时间

    private var timeContent: some View {
        let snapshot = ClockFormat.snapshot(now, config: config)
        return VStack(alignment: .leading, spacing: 2) {
            Text(snapshot.clockText)
                .font(.system(size: valueSize + 8, weight: .thin))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .contentTransition(.numericText())
            Text("\(snapshot.weekdayText) · \(snapshot.dateText)")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(tint.opacity(0.42))
                .lineLimit(1)
        }
        .foregroundStyle(tint)
    }

    // MARK: - 日期

    private var dateContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(monthTitle)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(tint.opacity(0.45))
            Text(dayNumber)
                .font(.system(size: valueSize + 18, weight: .thin))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.4)
            Text(weekdayTitle)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(tint.opacity(0.42))
        }
        .foregroundStyle(tint)
    }

    // MARK: - 日历

    private var calendarContent: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(monthTitle) · \(weekdayTitle)")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(tint.opacity(0.45))

            Text(dayNumber)
                .font(.system(size: valueSize, weight: .thin))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .foregroundStyle(tint)

            progressBar(fraction: yearFraction)
                .frame(height: 3)

            Text("本年第 \(dayOfYear) 天")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(tint.opacity(0.35))
        }
    }

    // MARK: - 天气

    private var weatherContent: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(config.weatherText)
                .font(.system(size: valueSize, weight: .thin))
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .foregroundStyle(tint)
            Text("在设置里填温度 · WeatherKit 需付费账号")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(tint.opacity(0.32))
                .lineLimit(2)
        }
    }

    // MARK: - 电量

    private var batteryContent: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(percentText)
                .font(.system(size: valueSize, weight: .thin))
                .monospacedDigit()
                .foregroundStyle(tint)

            progressBar(fraction: batteryFraction)
                .frame(height: 5)

            Text(batteryCaption)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(tint.opacity(0.35))
        }
    }

    // MARK: - 图片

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
                        .font(.system(size: 22, weight: .light))
                    Text("在设置里选一张照片")
                        .font(.system(size: 10, weight: .medium))
                }
                .foregroundStyle(tint.opacity(0.35))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    // MARK: - 歌词

    private var lyricContent: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(firstLyricLine)
                .font(.system(size: compact ? 15 : 20, weight: .medium))
                .lineLimit(compact ? 2 : 3)
                .foregroundStyle(tint.opacity(0.86))
            Text("歌词模式里可看整段")
                .font(.system(size: 10, weight: .medium))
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

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        WidgetCard(slot: .calendar, now: Date(), config: Config())
            .frame(width: 300, height: 190)
    }
    .preferredColorScheme(.dark)
}
