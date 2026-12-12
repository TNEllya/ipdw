//
//  WidgetsPage.swift
//  ipdw
//
//  小组件页：左右两栏，各自独立上下滑切换组件（对齐官方待机）。
//  两栏互不影响：左栏滑到哪、右栏停在哪，分别存在 Config.widgetLeft / widgetRight。
//

import SwiftUI

struct WidgetsPage: View {
    let config: Config
    @Binding var leftIndex: Int
    @Binding var rightIndex: Int
    let arbiter: AxisArbiter

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        TimelineView(.periodic(from: Date(), by: 1)) { context in
            layout(now: context.date)
        }
    }

    private func layout(now: Date) -> some View {
        GeometryReader { geo in
            HStack(spacing: 18) {
                column(.left, index: $leftIndex, now: now)
                column(.right, index: $rightIndex, now: now)
            }
            .padding(.horizontal, max(30, geo.size.width * 0.055))
            .padding(.vertical, max(18, geo.size.height * 0.07))
        }
    }

    private func column(_ column: WidgetColumn, index: Binding<Int>, now: Date) -> some View {
        let slots = column.slots

        return VStack(spacing: 10) {
            VerticalPager(count: slots.count, index: index, arbiter: arbiter) { i in
                WidgetCard(slot: slots[min(max(i, 0), slots.count - 1)],
                           now: now,
                           config: config)
                    .padding(.horizontal, 6)
            }

            columnDots(count: slots.count, index: index.wrappedValue)
                .opacity(0.85)
        }
    }

    private func columnDots(count: Int, index: Int) -> some View {
        HStack(spacing: 5) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(Palette.primary(scheme).opacity(i == index ? 0.5 : 0.16))
                    .frame(width: i == index ? 12 : 4, height: 3.5)
            }
        }
        .animation(.spring(response: 0.34, dampingFraction: 0.82), value: index)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        WidgetsPage(config: Config(), leftIndex: .constant(0), rightIndex: .constant(0), arbiter: AxisArbiter())
    }
    .preferredColorScheme(.dark)
}
