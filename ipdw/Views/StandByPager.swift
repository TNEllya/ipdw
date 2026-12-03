//
//  StandByPager.swift
//  ipdw
//
//  水平分页：时钟 → 小组件 → 照片 → 歌词，左右滑切换。
//  用系统 TabView 的 page 样式：滑动由 UIKit 滚动层驱动，稳定 60/120Hz；
//  每页外面套一层 BurnInLayer，只对当前可见页做防烧屏微动。
//

import SwiftUI

struct StandByPager: View {
    let config: Config
    @Binding var page: PageKind
    @Binding var leftIndex: Int
    @Binding var rightIndex: Int
    let onTap: () -> Void

    private var scale: CGFloat { CGFloat(config.scale) }

    var body: some View {
        TabView(selection: $page) {
            BurnInLayer(enabled: config.oledGuard, scale: scale) {
                ClockPage(config: config)
            }
            .tag(PageKind.clock)

            BurnInLayer(enabled: config.oledGuard, scale: scale) {
                WidgetsPage(config: config, leftIndex: $leftIndex, rightIndex: $rightIndex)
            }
            .tag(PageKind.widgets)

            BurnInLayer(enabled: config.oledGuard, scale: scale) {
                PhotoPage(config: config)
            }
            .tag(PageKind.photo)

            BurnInLayer(enabled: config.oledGuard, scale: scale) {
                LyricsPage(config: config)
            }
            .tag(PageKind.lyrics)
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .onChange(of: page) { _, _ in
            Haptics.soft()
        }
        .simultaneousGesture(
            TapGesture().onEnded { onTap() }
        )
    }
}

#Preview {
    StandByPager(config: Config(),
                 page: .constant(.clock),
                 leftIndex: .constant(0),
                 rightIndex: .constant(0),
                 onTap: {})
        .environmentObject(SettingsStore())
        .preferredColorScheme(.dark)
}
