//
//  BurnInLayer.swift
//  ipdw
//
//  OLED 防烧屏的包装层：只给当前页的表盘做极小幅度位移 / 缩放 / 亮度呼吸。
//  时间线用 2 秒粒度（内部曲线自己插值），不会把外层分页容器卷进每秒重建。
//

import SwiftUI

struct BurnInLayer<Content: View>: View {
    let enabled: Bool
    let scale: CGFloat
    let content: () -> Content

    init(enabled: Bool, scale: CGFloat, @ViewBuilder content: @escaping () -> Content) {
        self.enabled = enabled
        self.scale = scale
        self.content = content
    }

    var body: some View {
        if enabled {
            TimelineView(.periodic(from: Date(), by: 2)) { context in
                content()
                    .scaleEffect(scale * BurnInGuard.scale(at: context.date))
                    .offset(BurnInGuard.offset(at: context.date))
                    .opacity(BurnInGuard.opacity(at: context.date))
                    .animation(.linear(duration: 1.2), value: context.date)
            }
        } else {
            content()
                .scaleEffect(scale)
        }
    }
}
