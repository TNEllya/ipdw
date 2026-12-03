//
//  BannerCenter.swift
//  ipdw
//
//  通知 / 信息弹窗：队列 + 顶部横幅，4.5 秒自动收起，可上滑或点击关掉。
//  系统层面我们只能拿到「本 App 自己的」通知（前台也会被系统吞掉），
//  所以这里接管 UNUserNotificationCenter 的前台回调，改成自绘横幅；
//  App 内部任何模块都可以调用 push() 直接弹一条。
//

import SwiftUI
import Combine
import UserNotifications

struct BannerItem: Identifiable, Equatable {
    let id = UUID()
    let source: String
    let title: String
    let body: String
}

final class BannerCenter: ObservableObject {
    static let shared = BannerCenter()

    @Published private(set) var items: [BannerItem] = []
    @Published private(set) var authorized = false

    private init() {}

    func push(source: String, title: String, body: String) {
        let item = BannerItem(source: source,
                              title: title.isEmpty ? source : title,
                              body: body)
        items.insert(item, at: 0)
        if items.count > 3 {
            items.removeLast(items.count - 3)
        }

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 4_500_000_000)
            self.dismiss(item.id)
        }
    }

    func dismiss(_ id: UUID) {
        items.removeAll { $0.id == id }
    }

    func dismissAll() {
        items.removeAll()
    }

    func setAuthorized(_ value: Bool) {
        authorized = value
    }

    /// 真发一条本地通知：走系统的授权 + 派发流程，前台由 NotificationBridge 转成自绘横幅。
    /// 授权被拒也不会「什么都没发生」——直接退回应用内横幅，至少能看到效果。
    func sendLocalNotification(source: String, after seconds: Double = 2.5) {
        let title = source == "信息" ? "张三" : "提醒事项"
        let body = source == "信息"
            ? "晚上七点老地方见，别又迟到。"
            : "该起来走两分钟了，顺便喝口水。"

        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.setAuthorized(granted)
            }

            guard granted else {
                DispatchQueue.main.async {
                    self.push(source: source, title: title, body: body)
                }
                return
            }

            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = nil

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
            let request = UNNotificationRequest(identifier: UUID().uuidString,
                                               content: content,
                                               trigger: trigger)
            center.add(request)
        }
    }
}

/// 前台通知 → 自绘横幅的桥
final class NotificationBridge: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationBridge()

    /// 只设置 delegate，不主动弹权限（权限等用户点「演示」时再要）
    func install() {
        let center = UNUserNotificationCenter.current()
        if center.delegate !== self {
            center.delegate = self
        }
    }

    /// App 在前台时，系统本来会弹自己的横幅；这里改成交给我们的浮层，避免重复
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        let content = notification.request.content
        let source = content.title == "张三" ? "信息" : "通知"

        DispatchQueue.main.async {
            BannerCenter.shared.push(source: source,
                                     title: content.title,
                                     body: content.body)
        }

        completionHandler([])
    }
}
