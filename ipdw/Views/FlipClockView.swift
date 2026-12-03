//
//  FlipClockView.swift
//  ipdw
//
//  翻页表盘：上下两半卡片 + 中缝，模仿实体翻页钟的切分。
//  卡片尺寸按可用高度比例计算，iPad 横屏同样撑满。
//

import SwiftUI

struct FlipClockView: View {
    let now: Date
    let config: Config

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let snapshot = ClockFormat.snapshot(now, config: config)
        let tint = config.theme.tint(for: scheme)

        GeometryReader { geo in
            let cardHeight = min(geo.size.height * 0.62, geo.size.width * 0.28)
            let cardWidth = cardHeight * 0.88
            let gap = cardWidth * 0.10

            HStack(spacing: gap) {
                FlipCard(text: snapshot.hourTextPadded, tint: tint,
                         cardWidth: cardWidth, cardHeight: cardHeight)

                FlipCard(text: snapshot.minuteText, tint: tint,
                         cardWidth: cardWidth, cardHeight: cardHeight)

                if config.showSeconds {
                    FlipCard(text: snapshot.secondText, tint: tint,
                             cardWidth: cardWidth * 0.66, cardHeight: cardHeight * 0.66)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

private struct FlipCard: View {
    let text: String
    let tint: Color
    let cardWidth: CGFloat
    let cardHeight: CGFloat

    @Environment(\.colorScheme) private var scheme

    private var radius: CGFloat { cardHeight * 0.09 }
    private var halfHeight: CGFloat { cardHeight * 0.48 }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(Palette.primary(scheme).opacity(0.055))

            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(Palette.primary(scheme).opacity(0.10), lineWidth: 1)

            VStack(spacing: 0) {
                half(top: true)
                half(top: false)
            }
        }
        .frame(width: cardWidth, height: cardHeight)
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }

    /// 用两个裁切过的 Text 拼出「上半片 / 下半片」，中缝由 4% 的间隙露出底色
    private func half(top: Bool) -> some View {
        Text(text)
            .font(.system(size: cardHeight * 0.64, weight: .semibold))
            .monospacedDigit()
            .contentTransition(.numericText())
            .animation(.snappy(duration: 0.3), value: text)
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .foregroundStyle(tint)
            .frame(width: cardWidth, height: cardHeight * 0.96)
            .frame(height: halfHeight, alignment: top ? .top : .bottom)
            .clipped()
            .overlay(alignment: top ? .bottom : .top) {
                Rectangle()
                    .fill(Palette.background(scheme).opacity(0.55))
                    .frame(height: max(1.5, cardHeight * 0.008))
            }
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        FlipClockView(now: Date(), config: Config())
            .padding(40)
    }
    .preferredColorScheme(.dark)
}
