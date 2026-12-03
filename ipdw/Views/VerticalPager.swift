//
//  VerticalPager.swift
//  ipdw
//
//  上下滑动的分页容器（用于小组件排列切换）。
//  用 simultaneousGesture，横向手势仍然交给外层的水平分页，两者互不抢。
//

import SwiftUI

struct VerticalPager<Content: View>: View {
    private let count: Int
    @Binding private var index: Int
    private let content: (Int) -> Content

    @State private var drag: CGFloat = 0

    init(count: Int,
         index: Binding<Int>,
         @ViewBuilder content: @escaping (Int) -> Content) {
        self.count = count
        self._index = index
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
                DragGesture(minimumDistance: 16)
                    .onChanged { value in
                        guard abs(value.translation.height) > abs(value.translation.width) else { return }
                        drag = value.translation.height
                    }
                    .onEnded { value in
                        guard abs(value.translation.height) > abs(value.translation.width),
                              abs(value.translation.height) > 12 else {
                            withAnimation(spring) { drag = 0 }
                            return
                        }

                        let threshold = height * 0.16
                        var next = index
                        if value.translation.height < -threshold, index < count - 1 { next = index + 1 }
                        if value.translation.height > threshold, index > 0 { next = index - 1 }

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
