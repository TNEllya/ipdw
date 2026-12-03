//
//  SettingsButton.swift
//  ipdw
//
//  右上角设置入口：常驻但很淡，点屏幕唤出控制条时变清晰。
//

import SwiftUI

struct SettingsButton: View {
    let action: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(action: action) {
            Image(systemName: "gearshape")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Palette.primary(scheme).opacity(0.42))
                .frame(width: 44, height: 34)
                .background(
                    Palette.chromeFill(scheme).opacity(scheme == .light ? 0.55 : 0.72),
                    in: Capsule()
                )
                .overlay(
                    Capsule().strokeBorder(Palette.hairline(scheme), lineWidth: 1)
                )
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("设置")
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        SettingsButton {}
    }
}
