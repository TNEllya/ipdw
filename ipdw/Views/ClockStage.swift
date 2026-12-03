//
//  ClockStage.swift
//  ipdw
//
//  表盘选择器：把「当前时间 + 配置」翻译成具体表盘，并统一内边距。
//  内边距按画面比例计算，iPhone 与 iPad 横屏都由同一套比例撑开。
//

import SwiftUI

struct ClockStage: View {
    let now: Date
    let config: Config

    var body: some View {
        GeometryReader { geo in
            // 横向 6%、纵向 9%，并给出最小留白，避免小屏挤到边缘
            let padH = max(48, geo.size.width * 0.06)
            let padV = max(30, geo.size.height * 0.09)

            face
                .padding(.horizontal, padH)
                .padding(.vertical, padV)
                .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    @ViewBuilder
    private var face: some View {
        switch config.face {
        case .digital:
            DigitalClockView(now: now, config: config)
        case .flip:
            FlipClockView(now: now, config: config)
        case .analog:
            AnalogClockView(now: now, config: config)
        case .world:
            WorldClockView(now: now, config: config)
        }
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        ClockStage(now: Date(), config: Config())
    }
    .preferredColorScheme(.dark)
}
