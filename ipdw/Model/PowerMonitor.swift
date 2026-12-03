//
//  PowerMonitor.swift
//  ipdw
//
//  电池电量 / 充电状态。待机显示靠「插电」判断是否进入常驻模式。
//

import Combine
import UIKit

final class PowerMonitor: ObservableObject {
    /// 0.0 ~ 1.0，模拟器上为 -1
    @Published private(set) var level: Float = 0
    @Published private(set) var charging: Bool = false
    @Published private(set) var full: Bool = false

    private var tokens: [NSObjectProtocol] = []

    init() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        refresh()

        let center = NotificationCenter.default
        let names: [Notification.Name] = [
            UIDevice.batteryLevelDidChangeNotification,
            UIDevice.batteryStateDidChangeNotification
        ]

        for name in names {
            let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.refresh()
            }
            tokens.append(token)
        }
    }

    deinit {
        let center = NotificationCenter.default
        for token in tokens {
            center.removeObserver(token)
        }
    }

    private func refresh() {
        let device = UIDevice.current
        level = device.batteryLevel

        switch device.batteryState {
        case .charging:
            charging = true
            full = false
        case .full:
            charging = true
            full = true
        default:
            charging = false
            full = false
        }
    }
}
