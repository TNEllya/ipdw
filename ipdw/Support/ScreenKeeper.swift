//
//  ScreenKeeper.swift
//  ipdw
//
//  屏幕常亮 / 亮度控制。
//  注意：iOS 不允许第三方 App 关闭系统自动锁定，只能声明「在使用期间不要熄屏」。
//

import UIKit

enum ScreenKeeper {

    /// App 在前台时禁止自动熄屏
    static func keepAwake(_ on: Bool) {
        UIApplication.shared.isIdleTimerDisabled = on
    }

    /// 找到当前活跃窗口所在的屏幕（兼容多场景）
    static var activeScreen: UIScreen? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        if let active = scenes.first(where: { $0.activationState == .foregroundActive }) {
            return active.screen
        }
        return scenes.first?.screen
    }

    static func setBrightness(_ value: CGFloat) {
        guard let screen = activeScreen else { return }
        screen.brightness = min(max(value, 0), 1)
    }

    static var brightness: CGFloat {
        activeScreen?.brightness ?? 1
    }
}
