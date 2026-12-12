//
//  VerticalPager.swift
//  ipdw
//
//  上下滑动的分页容器（用于小组件排列切换）。
//  和 HorizontalPager 共用 AxisArbiter：一次手势只会锁定一个方向，
//  纵滑时外层水平分页不会跟着动，横滑时这里也不会跟着滚。
//

import SwiftUI

struct VerticalPager<Content: View>: View {
    private let count: Int
    @Binding private var index: Int
    private let arbiter: AxisArbiter
    private let content: (Int) -> Content

    @State private var drag: CGFloat = 0
    @State private var isDragging = false

    init(count: Int,
         index: Binding<Int>,
         arbiter: AxisArbiter,
         @ViewBuilder content: @escaping (Int) -> Content) {
        self.count = count
        self._index = index
        self.arbiter = arbiter
        self.content = content
    }

    private var spring: Animation {
        .spring(response: 0.44, dampingFraction: 0.86, blendDuration: 0.2)
    }

    var body: some View {
        GeometryReader { geo in
            let height = max(geo.size.height, 1)

            ZStack {
                ForEach(visibleIndices, id: \.self) { i in
                    content(i)
                        .frame(width: geo.size.width, height: height)
                        .offset(y: CGFloat(i - index) * height + drag)
                }
            }
            .frame(width: geo.size.width, height: height)
            .contentShape(Rectangle())
            .simultaneousGesture(
                DragGesture(minimumDistance: 8, coordinateSpace: .local)
                    .onChanged { value in
                        guard arbiter.axis(for: value.translation) == .vertical else { return }
                        isDragging = true
                        let raw = value.translation.height
                        let engaged = max(0, abs(raw) - arbiter.verticalEngage)
                        drag = raw < 0 ? -engaged : engaged
                    }
                    .onEnded { value in
                        // 注意：水平分页的 onEnded 可能先跑并把仲裁器复位，
                        // 所以这里不能再查一次 axis(for:)，必须用拖动过程中记下的锁。
                        let wasDragging = isDragging
                        isDragging = false
                        arbiter.reset()

                        guard wasDragging else {
                            withAnimation(spring) { drag = 0 }
                            return
                        }

                        // 预测位移：短促的快滑也能切过去
                        let predicted = value.predictedEndTranslation.height
                        let projected = drag + (predicted - value.translation.height) * 0.4
                        let threshold = height * 0.16

                        var next = index
                        if projected < -threshold, index < count - 1 { next = index + 1 }
                        if projected > threshold, index > 0 { next = index - 1 }

                        let moved = next != index
                        withAnimation(spring) {
                            index = next
                            drag = 0
                        }
                        if moved { Haptics.selection() }
                    }
            )
            .animation(spring, value: index)
        }
    }

    private var visibleIndices: [Int] {
        [index - 1, index, index + 1].filter { $0 >= 0 && $0 < count }
    }
}
