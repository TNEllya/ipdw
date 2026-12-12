//
//  StandByPager.swift
//  ipdw
//
//  水平分页：时钟 → 小组件 → 照片 → 歌词，左右滑切换。
//  用自写的 HorizontalPager（纯 SwiftUI 拖拽 + 方向仲裁），不再用 TabView(.page)：
//  系统的 UIScrollView 分页会按速度预测翻页，纵滑时容易被横向抖动带跑。
//  四页全部常驻，歌词页的引擎 / 匹配状态不会因为翻页被销毁。
//

import SwiftUI

struct StandByPager: View {
    let config: Config
    @Binding var page: PageKind
    @Binding var leftIndex: Int
    @Binding var rightIndex: Int
    let onTap: () -> Void

    /// 水平分页与小组件页的纵向分页共用，保证一次手势只锁一个方向
    @State private var arbiter = AxisArbiter()

    private var scale: CGFloat { CGFloat(config.scale) }

    private var pageIndex: Binding<Int> {
        Binding(
            get: { page.index },
            set: { page = PageKind.at($0) }
        )
    }

    var body: some View {
        HorizontalPager(count: PageKind.allCases.count,
                        index: pageIndex,
                        arbiter: arbiter,
                        onTap: onTap) { i in
            BurnInLayer(enabled: config.oledGuard, scale: scale) {
                pageContent(PageKind.at(i))
            }
        }
    }

    @ViewBuilder
    private func pageContent(_ kind: PageKind) -> some View {
        switch kind {
        case .clock:
            ClockPage(config: config)
        case .widgets:
            WidgetsPage(config: config,
                        leftIndex: $leftIndex,
                        rightIndex: $rightIndex,
                        arbiter: arbiter)
        case .photo:
            PhotoPage(config: config)
        case .lyrics:
            LyricsPage(config: config, active: page == .lyrics)
        }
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
