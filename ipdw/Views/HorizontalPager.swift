//
//  HorizontalPager.swift
//  ipdw
//
//  自写的水平分页容器，替代 TabView(.page)。
//  系统分页底层是 UIScrollView，会按速度预测翻页，纵滑时手指的一点横向抖动
//  就被它当成翻页；这里改成纯 SwiftUI 拖拽，并用 AxisArbiter 和纵向分页共用
//  同一把「方向锁」，纵滑绝不会带动横向分页。
//

import SwiftUI

struct HorizontalPager<Content: View>: View {
    private let count: Int
    @Binding private var index: Int
    private let arbiter: AxisArbiter
    private let onTap: () -> Void
    private let content: (Int) -> Content

    @State private var drag: CGFloat = 0
    @State private var isDragging = false

    init(count: Int,
         index: Binding<Int>,
         arbiter: AxisArbiter,
         onTap: @escaping () -> Void,
         @ViewBuilder content: @escaping (Int) -> Content) {
        self.count = count
        self._index = index
        self.arbiter = arbiter
        self.onTap = onTap
        self.content = content
    }

    private var spring: Animation {
        .spring(response: 0.42, dampingFraction: 0.88, blendDuration: 0.2)
    }

    var body: some View {
        GeometryReader { geo in
            let width = max(geo.size.width, 1)
            let height = max(geo.size.height, 1)

            HStack(spacing: 0) {
                ForEach(0..<count, id: \.self) { i in
                    content(i)
                        .frame(width: width, height: height)
                }
            }
            .frame(width: width * CGFloat(max(count, 1)), height: height, alignment: .leading)
            .offset(x: -CGFloat(index) * width + drag)
            .contentShape(Rectangle())
            .simultaneousGesture(dragGesture(width: width))
            .simultaneousGesture(TapGesture().onEnded { onTap() })
            .animation(spring, value: index)
        }
        .clipped()
    }

    private func dragGesture(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 6, coordinateSpace: .local)
            .onChanged { value in
                // 只有仲裁结果明确是横向才动；纵向手势在这里完全无效
                guard arbiter.axis(for: value.translation) == .horizontal else { return }
                isDragging = true

                let raw = value.translation.width
                let engaged = max(0, abs(raw) - arbiter.horizontalEngage)
                var delta = raw < 0 ? -engaged : engaged
                let atFirst = index == 0 && delta > 0
                let atLast = index == count - 1 && delta < 0
                if atFirst || atLast { delta *= 0.28 }   // 边缘橡皮筋
                drag = delta
            }
            .onEnded { value in
                let wasDragging = isDragging
                isDragging = false
                arbiter.reset()

                guard wasDragging else {
                    withAnimation(spring) { drag = 0 }
                    return
                }

                // 用预测位移判断：短促快滑也能翻页
                let predicted = value.predictedEndTranslation.width
                let projected = drag + (predicted - value.translation.width) * 0.45
                var target = index
                if projected < -width * 0.22 { target = min(index + 1, count - 1) }
                if projected > width * 0.22 { target = max(index - 1, 0) }

                let moved = target != index
                withAnimation(spring) {
                    drag = 0
                    if moved { index = target }
                }
                if moved { Haptics.soft() }
            }
    }
}
