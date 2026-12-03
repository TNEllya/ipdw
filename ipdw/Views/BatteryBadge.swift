//
//  BatteryBadge.swift
//  ipdw
//
//  右上角电量胶囊。模拟器没有电池时显示 --。
//

import SwiftUI

struct BatteryBadge: View {
    let level: Float
    let charging: Bool
    let tint: Color

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
            Text(percentText)
                .font(.system(size: 12, weight: .semibold))
                .monospacedDigit()
        }
        .foregroundStyle(tint.opacity(0.62))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(tint.opacity(0.10), in: Capsule())
        .overlay(Capsule().strokeBorder(Palette.hairline(scheme), lineWidth: 0.5))
    }

    private var percentText: String {
        guard level >= 0 else { return "--" }
        return "\(Int((level * 100).rounded()))%"
    }

    private var symbol: String {
        if charging { return "bolt.fill" }
        guard level >= 0 else { return "battery.0percent" }
        return "battery.75percent"
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        BatteryBadge(level: 0.72, charging: false, tint: Color(white: 0.97))
    }
}
