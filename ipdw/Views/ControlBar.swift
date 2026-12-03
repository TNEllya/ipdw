//
//  ControlBar.swift
//  ipdw
//
//  隐藏式控制条：点一下屏幕出现，6 秒后自动收起。
//

import SwiftUI

struct ControlBar: View {
    @EnvironmentObject private var settings: SettingsStore
    @Environment(\.colorScheme) private var scheme

    @Binding var showSettings: Bool
    let onCycleFace: () -> Void

    var body: some View {
        HStack(spacing: 24) {
            barButton(settings.config.face.symbol, "换表盘") {
                onCycleFace()
            }

            barButton(settings.config.showSeconds ? "timer" : "circle.dashed", "显示秒") {
                settings.config.showSeconds.toggle()
            }

            barButton("clock", settings.config.use24Hour ? "24 小时制" : "12 小时制") {
                settings.config.use24Hour.toggle()
            }

            barButton("slider.horizontal.3", "设置") {
                showSettings = true
            }
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 14)
        .background(Palette.chromeFill(scheme), in: Capsule())
        .overlay(
            Capsule().strokeBorder(Palette.hairline(scheme), lineWidth: 1)
        )
    }

    private func barButton(_ symbol: String,
                           _ title: String,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 19, weight: .semibold))
                .frame(width: 32, height: 30)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Palette.primary(scheme).opacity(0.85))
        .accessibilityLabel(title)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        ControlBar(showSettings: .constant(false), onCycleFace: {})
            .environmentObject(SettingsStore())
    }
    .preferredColorScheme(.dark)
}
