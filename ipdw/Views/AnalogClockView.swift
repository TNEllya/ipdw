//
//  AnalogClockView.swift
//  ipdw
//
//  指针表盘：Canvas 直接画刻度与三根指针，随设备时区走。
//

import SwiftUI

struct AnalogClockView: View {
    let now: Date
    let config: Config

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let snapshot = ClockFormat.snapshot(now, config: config)
        let tint = config.theme.tint(for: scheme)

        VStack(spacing: 18) {
            Canvas { context, size in
                draw(context: context, size: size, snapshot: snapshot, tint: tint)
            }
            .aspectRatio(1, contentMode: .fit)

            if config.showDate {
                Text("\(snapshot.dateText)   \(snapshot.weekdayText)")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(tint.opacity(0.45))
            }
        }
    }

    private func draw(context: GraphicsContext, size: CGSize, snapshot: ClockSnapshot, tint: Color) {
        let side = min(size.width, size.height)
        guard side > 1 else { return }

        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let radius = side * 0.46

        // 外圈
        let ringRect = CGRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        )
        context.stroke(
            Path(ellipseIn: ringRect),
            with: .color(tint.opacity(0.14)),
            lineWidth: max(1, side * 0.004)
        )

        // 60 格刻度，整点加粗
        for index in 0..<60 {
            let isMajor = index % 5 == 0
            let angle = Double(index) / 60.0 * 2 * Double.pi - Double.pi / 2
            let inner = radius * (isMajor ? 0.85 : 0.915)
            let outer = radius * 0.95

            var tick = Path()
            tick.move(to: point(center: center, angle: angle, distance: inner))
            tick.addLine(to: point(center: center, angle: angle, distance: outer))

            context.stroke(
                tick,
                with: .color(tint.opacity(isMajor ? 0.72 : 0.26)),
                style: StrokeStyle(
                    lineWidth: isMajor ? side * 0.010 : side * 0.0035,
                    lineCap: .round
                )
            )
        }

        // 指针角度：正上方为 0，顺时针
        let hourAngle = (Double(snapshot.hour24 % 12) + Double(snapshot.minute) / 60.0)
            / 12.0 * 2 * Double.pi - Double.pi / 2
        let minuteAngle = (Double(snapshot.minute) + Double(snapshot.second) / 60.0)
            / 60.0 * 2 * Double.pi - Double.pi / 2
        let secondAngle = Double(snapshot.second) / 60.0 * 2 * Double.pi - Double.pi / 2

        hand(context: context, center: center, angle: hourAngle,
             from: -radius * 0.08, to: radius * 0.48,
             width: side * 0.020, color: tint)

        hand(context: context, center: center, angle: minuteAngle,
             from: -radius * 0.10, to: radius * 0.70,
             width: side * 0.013, color: tint)

        if config.showSeconds {
            hand(context: context, center: center, angle: secondAngle,
                 from: -radius * 0.16, to: radius * 0.80,
                 width: side * 0.006, color: tint.opacity(0.65))
        }

        let dot = side * 0.013
        context.fill(
            Path(ellipseIn: CGRect(
                x: center.x - dot,
                y: center.y - dot,
                width: dot * 2,
                height: dot * 2
            )),
            with: .color(tint)
        )
    }

    private func point(center: CGPoint, angle: Double, distance: CGFloat) -> CGPoint {
        CGPoint(
            x: center.x + CGFloat(cos(angle)) * distance,
            y: center.y + CGFloat(sin(angle)) * distance
        )
    }

    private func hand(context: GraphicsContext,
                      center: CGPoint,
                      angle: Double,
                      from: CGFloat,
                      to: CGFloat,
                      width: CGFloat,
                      color: Color) {
        var path = Path()
        path.move(to: point(center: center, angle: angle, distance: from))
        path.addLine(to: point(center: center, angle: angle, distance: to))
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        AnalogClockView(now: Date(), config: Config())
            .padding(60)
    }
    .preferredColorScheme(.dark)
}
