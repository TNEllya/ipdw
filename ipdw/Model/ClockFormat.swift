//
//  ClockFormat.swift
//  ipdw
//
//  时间 → 文本。全部走 Calendar + DateFormatter，跟随设备时区与语言。
//

import Foundation

struct ClockSnapshot {
    let hour24: Int
    let minute: Int
    let second: Int

    /// 12 小时制下不补零（9:05），24 小时制补零（09:05）
    let hourText: String
    /// 始终两位，翻页表盘用
    let hourTextPadded: String
    let minuteText: String
    let secondText: String
    /// 仅 12 小时制有值
    let period: String?

    let dateText: String
    let weekdayText: String
    let timeZone: TimeZone

    /// "9:05" / "09:05"
    var clockText: String { "\(hourText):\(minuteText)" }
}

enum ClockFormat {

    static func snapshot(_ date: Date, config: Config, timeZone: TimeZone = .current) -> ClockSnapshot {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        let parts = calendar.dateComponents([.hour, .minute, .second], from: date)
        let hour24 = parts.hour ?? 0
        let minute = parts.minute ?? 0
        let second = parts.second ?? 0

        let period: String?
        let displayHour: Int

        if config.use24Hour {
            period = nil
            displayHour = hour24
        } else {
            period = hour24 < 12 ? "AM" : "PM"
            let h12 = hour24 % 12
            displayHour = h12 == 0 ? 12 : h12
        }

        let paddedHour = String(format: "%02d", displayHour)
        let hourText = config.use24Hour ? paddedHour : "\(displayHour)"

        return ClockSnapshot(
            hour24: hour24,
            minute: minute,
            second: second,
            hourText: hourText,
            hourTextPadded: paddedHour,
            minuteText: String(format: "%02d", minute),
            secondText: String(format: "%02d", second),
            period: period,
            dateText: dateText(date, timeZone: timeZone),
            weekdayText: weekdayText(date, timeZone: timeZone),
            timeZone: timeZone
        )
    }

    static func dateText(_ date: Date, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.autoupdatingCurrent
        formatter.timeZone = timeZone
        formatter.setLocalizedDateFormatFromTemplate("MMMd")
        return formatter.string(from: date)
    }

    static func weekdayText(_ date: Date, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.autoupdatingCurrent
        formatter.timeZone = timeZone
        formatter.setLocalizedDateFormatFromTemplate("EEEE")
        return formatter.string(from: date)
    }

    /// 只取时分，用于世界时钟的小字
    static func shortTime(_ date: Date, config: Config, timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        let parts = calendar.dateComponents([.hour, .minute], from: date)
        let hour24 = parts.hour ?? 0
        let minute = parts.minute ?? 0

        if config.use24Hour {
            return String(format: "%02d:%02d", hour24, minute)
        }

        let h12 = hour24 % 12
        let display = h12 == 0 ? 12 : h12
        return String(format: "%d:%02d", display, minute)
    }
}
