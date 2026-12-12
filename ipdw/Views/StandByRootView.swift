//
//  StandByRootView.swift
//  ipdw
//
//  待机显示主界面：平面背景 + 四页横向分页 + 右上角设置入口 + 隐藏式控制条 + 暗化 + OLED 防烧屏 + 通知横幅。
//  仅横屏设计，iPhone 与 iPad 共用同一套比例布局。
//

import SwiftUI

struct StandByRootView: View {
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var power: PowerMonitor
    @EnvironmentObject private var banners: BannerCenter
    @Environment(\.colorScheme) private var scheme

    @State private var chromeVisible = true
    @State private var showSettings = false

    private let weather = WeatherService.shared

    var body: some View {
        GeometryReader { geo in
            ZStack {
                StandByBackground()
                    .contentShape(Rectangle())
                    .onTapGesture { toggleChrome() }

                StandByPager(config: settings.config,
                             page: $settings.config.page,
                             leftIndex: $settings.config.widgetLeft,
                             rightIndex: $settings.config.widgetRight,
                             onTap: toggleChrome)

                // 控制条收起后的暗化层，不拦截手势
                Color.black
                    .opacity(chromeVisible ? 0 : settings.config.dimOpacity)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .animation(.easeInOut(duration: 0.4), value: chromeVisible)

                topOverlay(size: geo.size)
                bottomOverlay(size: geo.size)

                if settings.config.showBanners {
                    BannerOverlay()
                }
            }
        }
        .ignoresSafeArea()
        .sheet(isPresented: $showSettings) {
            SettingsSheet()
                .environmentObject(settings)
                .environmentObject(banners)
        }
        .task {
            // 首次进入给 6 秒看到控制条，然后自动进入「待机」状态
            try? await Task.sleep(nanoseconds: 6_000_000_000)
            withAnimation(.easeInOut(duration: 0.4)) {
                chromeVisible = false
            }
        }
        .task(id: settings.config.weatherKey) {
            // 进前台先补一次，之后每 15 分钟更新；换城市会取消旧任务重新来
            await refreshWeather()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 15 * 60 * 1_000_000_000)
                if Task.isCancelled { break }
                await refreshWeather()
            }
        }
    }

    @MainActor
    private func refreshWeather() async {
        await weather.refresh(place: settings.config.weatherPlace,
                              latitude: settings.config.weatherLatitude,
                              longitude: settings.config.weatherLongitude)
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

        VStack(spacing: 12) {
            Spacer()

            if chromeVisible {
                ControlBar(showSettings: $showSettings) {
                    settings.cycleFace()
                }
                .padding(.bottom, settings.config.showPageDots ? 4 : bottomInset)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if !settings.config.keepAwake || (power.level >= 0 && !power.charging) {
                Text(settings.config.keepAwake ? "接入电源以保持常亮" : "常亮已关闭")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.primary(scheme).opacity(0.30))
            }

            if settings.config.showPageDots {
                PageDots(count: PageKind.allCases.count, index: settings.config.page.index)
                    .padding(.bottom, chromeVisible ? bottomInset * 0.55 : bottomInset * 0.8)
                    .opacity(chromeVisible ? 1 : 0.45)
                    .animation(.easeInOut(duration: 0.35), value: chromeVisible)
            }
        }
    }

    // MARK: - 行为

    private func toggleChrome() {
        withAnimation(.easeInOut(duration: 0.25)) {
            chromeVisible.toggle()
        }
    }
}

#Preview {
    StandByRootView()
        .environmentObject(SettingsStore())
        .environmentObject(PowerMonitor())
        .environmentObject(BannerCenter.shared)
        .preferredColorScheme(.dark)
}
