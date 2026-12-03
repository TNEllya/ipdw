//
//  DigitalClockView.swift
//  ipdw
//
//  数字表盘：超大细体时间 + 可选秒 + 日期/星期。字体为系统 SF Pro。
//

import SwiftUI

struct DigitalClockView: View {
    let now: Date
    let config: Config

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let snapshot = ClockFormat.snapshot(now, config: config)
        let tint = config.theme.tint(for: scheme)

        GeometryReader { geo in
            let base = min(geo.size.width / 3.15, geo.size.height / 1.55)

            VStack(spacing: base * 0.05) {
                HStack(alignment: .firstTextBaseline, spacing: base * 0.06) {
                    Text(snapshot.clockText)
                        .font(.system(size: base, weight: .thin))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .animation(.snappy(duration: 0.26), value: snapshot.clockText)
                        .foregroundStyle(tint)

                    HStack(alignment: .firstTextBaseline, spacing: base * 0.045) {
                        if config.showSeconds {
                            Text(snapshot.secondText)
                                .font(.system(size: base * 0.30, weight: .light))
                                .monospacedDigit()
                                .contentTransition(.numericText(countsDown: true))
                                .animation(.snappy(duration: 0.22), value: snapshot.secondText)
                                .foregroundStyle(tint.opacity(0.55))
                        }

                        if let period = snapshot.period {
                            Text(period)
                                .font(.system(size: base * 0.20, weight: .semibold))
                                .foregroundStyle(tint.opacity(0.45))
                        }
                    }
                    .padding(.bottom, base * 0.08)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.35)

                if config.showDate || config.showWeekday {
                    HStack(spacing: base * 0.12) {
                        if config.showWeekday {
                            Text(snapshot.weekdayText)
                                .font(.system(size: base * 0.15, weight: .semibold))
                                .foregroundStyle(tint.opacity(0.55))
                        }
                        if config.showDate {
                            Text(snapshot.dateText)
                                .font(.system(size: base * 0.15, weight: .medium))
                                .foregroundStyle(tint.opacity(0.40))
                        }
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        DigitalClockView(now: Date(), config: Config())
    }
    .preferredColorScheme(.dark)
}
