//
//  WorldClockView.swift
//  ipdw
//
//  世界时钟：左侧本地时间，右侧最多 4 个城市。
//

import SwiftUI

struct WorldClockView: View {
    let now: Date
    let config: Config

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let tint = config.theme.tint(for: scheme)
        let local = ClockFormat.snapshot(now, config: config)

        GeometryReader { geo in
            let base = min(geo.size.width / 4.4, geo.size.height / 1.7)

            HStack(alignment: .center, spacing: geo.size.width * 0.06) {
                VStack(alignment: .leading, spacing: base * 0.05) {
                    Text(local.clockText)
                        .font(.system(size: base, weight: .thin))
                        .monospacedDigit()
                        .foregroundStyle(tint)

                    Text("本地 · \(local.dateText)")
                        .font(.system(size: base * 0.13, weight: .medium))
                        .foregroundStyle(tint.opacity(0.42))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.4)

                if !config.worldCities.isEmpty {
                    Rectangle()
                        .fill(tint.opacity(0.10))
                        .frame(width: 1, height: base * 1.9)

                    VStack(alignment: .leading, spacing: base * 0.11) {
                        ForEach(config.worldCities, id: \.self) { identifier in
                            CityRow(identifier: identifier, now: now, config: config, base: base)
                        }
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

private struct CityRow: View {
    let identifier: String
    let now: Date
    let config: Config
    let base: CGFloat

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let timeZone = TimeZone(identifier: identifier) ?? .current
        let snapshot = ClockFormat.snapshot(now, config: config, timeZone: timeZone)
        let tint = config.theme.tint(for: scheme)

        HStack(spacing: base * 0.18) {
            Text(CityCatalog.title(for: identifier))
                .font(.system(size: base * 0.14, weight: .medium))
                .foregroundStyle(tint.opacity(0.42))
                .frame(minWidth: base * 0.75, alignment: .leading)

            Text(snapshot.clockText)
                .font(.system(size: base * 0.26, weight: .light))
                .monospacedDigit()
                .foregroundStyle(tint.opacity(0.88))

            if let period = snapshot.period {
                Text(period)
                    .font(.system(size: base * 0.10, weight: .semibold))
                    .foregroundStyle(tint.opacity(0.38))
            }
        }
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        WorldClockView(now: Date(), config: Config())
            .padding(60)
    }
    .preferredColorScheme(.dark)
}
