//
//  ClockPage.swift
//  ipdw
//
//  时钟页：自己带一个每秒的时间线，避免把整个分页容器一起重建。
//

import SwiftUI

struct ClockPage: View {
    let config: Config

    var body: some View {
        TimelineView(.periodic(from: Date(), by: 1)) { context in
            ClockStage(now: context.date, config: config)
        }
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        ClockPage(config: Config())
    }
    .preferredColorScheme(.dark)
}
