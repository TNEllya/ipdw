//
//  ipdwApp.swift
//  ipdw
//
//  App 入口。SwiftUI 生命周期；外观跟随设置，常亮由设置开关控制，通知桥在这里安装。
//

import SwiftUI

@main
struct IpdwApp: App {
    @StateObject private var settings = SettingsStore()
    @StateObject private var power = PowerMonitor()
    @StateObject private var banners = BannerCenter.shared

    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            StandByRootView()
                .environmentObject(settings)
                .environmentObject(power)
                .environmentObject(banners)
                // nil = 跟随系统，SwiftUI 会跟着系统深色模式自动切换
                .preferredColorScheme(settings.config.appearance.colorScheme)
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
                .task {
                    NotificationBridge.shared.install()
                }
                .onAppear {
                    applyAwake()
                }
                .onChange(of: scenePhase) { _, phase in
                    applyAwake(phase)
                }
                .onChange(of: settings.config.keepAwake) { _, _ in
                    applyAwake()
                }
        }
    }

    /// 只有「设置里开了常亮」且「App 在前台」时才禁止自动熄屏。
    /// 退到后台必须还原，否则系统会回收进程。
    private func applyAwake(_ phase: ScenePhase = .active) {
        ScreenKeeper.keepAwake(settings.config.keepAwake && phase == .active)
    }
}
