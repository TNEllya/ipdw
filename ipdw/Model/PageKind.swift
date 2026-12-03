//
//  PageKind.swift
//  ipdw
//
//  水平分页（左右滑）与小组件排列（上下滑）。
//  参考原版 StandBy：一类是「小组件页」，页内还有多套排列可以上下切换。
//

import SwiftUI

/// 左右滑动的四种页面
enum PageKind: String, Codable, CaseIterable, Identifiable {
    case clock
    case widgets
    case photo
    case lyrics

    var id: String { rawValue }

    var title: String {
        switch self {
        case .clock:   return "时钟"
        case .widgets: return "小组件"
        case .photo:   return "照片"
        case .lyrics:  return "歌词"
        }
    }

    var symbol: String {
        switch self {
        case .clock:   return "clock"
        case .widgets: return "square.grid.2x2"
        case .photo:   return "photo"
        case .lyrics:  return "music.note.list"
        }
    }

    var index: Int {
        switch self {
        case .clock:   return 0
        case .widgets: return 1
        case .photo:   return 2
        case .lyrics:  return 3
        }
    }

    static func at(_ index: Int) -> PageKind {
        switch index {
        case 1:  return .widgets
        case 2:  return .photo
        case 3:  return .lyrics
        default: return .clock
        }
    }
}

/// 小组件种类
enum WidgetSlot: String, Codable, CaseIterable, Identifiable {
    case analog
    case month
    case time
    case date
    case calendar
    case weather
    case battery
    case photo
    case lyric

    var id: String { rawValue }

    var title: String {
        switch self {
        case .analog:   return "指针"
        case .month:    return "月历"
        case .time:     return "时间"
        case .date:     return "日期"
        case .calendar: return "日历"
        case .weather:  return "天气"
        case .battery:  return "电量"
        case .photo:    return "图片"
        case .lyric:    return "歌词"
        }
    }

    var symbol: String {
        switch self {
        case .analog:   return "clock"
        case .month:    return "calendar"
        case .time:     return "clock.badge"
        case .date:     return "calendar.badge.plus"
        case .calendar: return "calendar.badge.clock"
        case .weather:  return "cloud.sun"
        case .battery:  return "battery.75percent"
        case .photo:    return "photo"
        case .lyric:    return "music.note"
        }
    }
}

/// 一屏小组件的排列
struct WidgetStack: Identifiable, Equatable {
    let id: Int
    let title: String
    let slots: [WidgetSlot]

    /// 四套预设排列，上下滑动切换。第一套对齐官方待机：左指针表盘 + 右月历。
    static let presets: [WidgetStack] = [
        WidgetStack(id: 0, title: "指针 + 月历", slots: [.analog, .month]),
        WidgetStack(id: 1, title: "时间 + 天气", slots: [.time, .weather]),
        WidgetStack(id: 2, title: "单一图片", slots: [.photo]),
        WidgetStack(id: 3, title: "日期 + 电量 + 歌词", slots: [.date, .battery, .lyric])
    ]

    static func stack(at index: Int) -> WidgetStack {
        guard index >= 0, index < presets.count else { return presets[0] }
        return presets[index]
    }
}
