//
//  WidgetsPage.swift
//  ipdw
//
//  小组件页：一屏排一套小组件，上下滑切换排列
//  （时间+日历 / 天气+时间 / 单一图片 / 日期+电量+歌词）。
//

import SwiftUI

struct WidgetsPage: View {
    let config: Config
    @Binding var stackIndex: Int

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        TimelineView(.periodic(from: Date(), by: 1)) { context in
            layout(now: context.date)
        }
    }

    private func layout(now: Date) -> some View {
        GeometryReader { geo in
            VerticalPager(count: WidgetStack.presets.count, index: $stackIndex) { i in
                let stack = WidgetStack.stack(at: i)
                let compact = stack.slots.count >= 3

                VStack(spacing: 14) {
                    HStack(spacing: 14) {
                        ForEach(stack.slots) { slot in
                            WidgetCard(slot: slot,
                                       now: now,
                                       config: config,
                                       compact: compact)
                        }
                    }
                    .padding(.horizontal, max(28, geo.size.width * 0.06))

                    stackDots(count: WidgetStack.presets.count, index: stackIndex)
                }
                .padding(.vertical, max(16, geo.size.height * 0.06))
            }
        }
    }

    private func stackDots(count: Int, index: Int) -> some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(Palette.primary(scheme).opacity(i == index ? 0.55 : 0.18))
                    .frame(width: i == index ? 14 : 5, height: 4)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: index)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        WidgetsPage(config: Config(), stackIndex: .constant(0))
    }
    .preferredColorScheme(.dark)
}
