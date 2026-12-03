//
//  SettingsStore.swift
//  ipdw
//
//  设置的读写与持久化。用 JSON 存在 UserDefaults，方便以后迁移到 iCloud / App Group。
//

import Combine
import Foundation

final class SettingsStore: ObservableObject {
    /// 任何改动都会立刻落盘
    @Published var config: Config {
        didSet { persist() }
    }

    private static let storageKey = "ipdw.config.v1"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        if let data = defaults.data(forKey: SettingsStore.storageKey),
           let decoded = try? JSONDecoder().decode(Config.self, from: data) {
            self.config = decoded
        } else {
            self.config = Config()
        }
    }

    func persist() {
        guard let data = try? JSONEncoder().encode(config) else { return }
        defaults.set(data, forKey: SettingsStore.storageKey)
    }

    func reset() {
        config = Config()
    }

    /// 表盘循环切换：数字 → 翻页 → 指针 → 世界 → 数字
    func cycleFace() {
        let all = ClockFace.allCases
        guard let index = all.firstIndex(of: config.face) else { return }
        config.face = all[(index + 1) % all.count]
    }

    /// 页面循环切换：时钟 → 小组件 → 照片 → 歌词 → 时钟
    func cyclePage() {
        let all = PageKind.allCases
        guard let index = all.firstIndex(of: config.page) else { return }
        config.page = all[(index + 1) % all.count]
    }

    /// 小组件页左栏循环切换
    func cycleLeftWidget() {
        let count = WidgetColumn.left.slots.count
        guard count > 0 else { return }
        config.widgetLeft = (config.widgetLeft + 1) % count
    }

    /// 小组件页右栏循环切换
    func cycleRightWidget() {
        let count = WidgetColumn.right.slots.count
        guard count > 0 else { return }
        config.widgetRight = (config.widgetRight + 1) % count
    }
}
