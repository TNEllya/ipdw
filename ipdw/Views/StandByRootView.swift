//
//  StandByRootView.swift
//  ipdw
//
//  待机显示主界面：平面背景 + 表盘 + 右上角设置按钮 + 隐藏式控制条 + 暗化 + OLED 防烧屏。
//  仅横屏设计，iPhone 与 iPad 共用同一套比例布局。
//

import SwiftUI

struct StandByRootView: View {
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var power: PowerMonitor
    @Environment(\.colorScheme) private var scheme

    @State private var chromeVisible = true
    @State private var showSettings = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                StandByBackground()
                    .contentShape(Rectangle())
                    .onTapGesture { toggleChrome() }

                TimelineView(.periodic(from: Date(), by: 1)) { context in
                    ClockStage(now: context.date, config: settings.config)
                        .scaleEffect(contentScale(at: context.date))
                        .offset(settings.config.oledGuard ? BurnInGuard.offset(at: context.date) : .zero)
                        .opacity(settings.config.oledGuard ? BurnInGuard.opacity(at: context.date) : 1)
                        .animation(.linear(duration: 1), value: context.date)
                        .contentShape(Rectangle())
                        .onTapGesture { toggleChrome() }
                }

                // 控制条收起后的暗化层，不拦截点击
                Color.black
                    .opacity(chromeVisible ? 0 : settings.config.dimOpacity)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .animation(.easeInOut(duration: 0.4), value: chromeVisible)

                topOverlay(size: geo.size)
                bottomOverlay(size: geo.size)
            }
        }
        .ignoresSafeArea()
        .sheet(isPresented: $showSettings) {
            SettingsSheet()
                .environmentObject(settings)
        }
        .task {
            // 首次进入给 6 秒看到控制条，然后自动进入「待机」状态
            try? await Task.sleep(nanoseconds: 6_000_000_000)
            withAnimation(.easeInOut(duration: 0.4)) {
                chromeVisible = false
            }
        }
    }

    // MARK: - 浮层

    /// 右上角：电量 + 设置按钮。按钮常驻，收起控制条后只是变淡，随时点得到。
    @ViewBuilder
    private func topOverlay(size: CGSize) -> some View {
        VStack {
            HStack(spacing: 10) {
                Spacer()

                if settings.config.showBattery {
                    BatteryBadge(
                        level: power.level,
                        charging: power.charging,
                        tint: settings.config.theme.tint(for: scheme)
                    )
                }

                SettingsButton {
                    showSettings = true
                }
                .opacity(chromeVisible ? 1 : 0.55)
                .animation(.easeInOut(duration: 0.4), value: chromeVisible)
            }
            .padding(.top, max(14, size.height * 0.045))
            .padding(.trailing, max(18, size.width * 0.025))

            Spacer()
        }
    }

    @ViewBuilder
    private func bottomOverlay(size: CGSize) -> some View {
        let bottomInset = max(18, size.height * 0.07)

        VStack {
            Spacer()

            if chromeVisible {
                ControlBar(showSettings: $showSettings) {
                    settings.cycleFace()
                }
                .padding(.bottom, bottomInset)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if !settings.config.keepAwake || (power.level >= 0 && !power.charging) {
                Text(settings.config.keepAwake ? "接入电源以保持常亮" : "常亮已关闭")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.primary(scheme).opacity(0.30))
                    .padding(.bottom, bottomInset * 0.6)
            }
        }
    }

    // MARK: - 行为

    private func toggleChrome() {
        withAnimation(.easeInOut(duration: 0.25)) {
            chromeVisible.toggle()
        }
    }

    /// 用户字号 × 防烧屏的微小缩放呼吸（1 ± 0.006）
    private func contentScale(at date: Date) -> CGFloat {
        let base = CGFloat(settings.config.scale)
        guard settings.config.oledGuard else { return base }
        return base * BurnInGuard.scale(at: date)
    }
}

#Preview {
    StandByRootView()
        .environmentObject(SettingsStore())
        .environmentObject(PowerMonitor())
        .preferredColorScheme(.dark)
}
