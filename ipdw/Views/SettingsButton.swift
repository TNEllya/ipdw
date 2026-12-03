//
//  SettingsButton.swift
//  ipdw
//
//  右上角设置入口：常驻但很淡，点屏幕唤出控制条时变清晰；按下有回弹。
//

import SwiftUI

struct SettingsButton: View {
    let action: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button {
            action()
            Haptics.light()
        } label: {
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
        .buttonStyle(ChromePressStyle())
        .accessibilityLabel("设置")
    }
}

/// 大块元素按下时的轻微回弹，比图标更收敛
struct ChromePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .opacity(configuration.isPressed ? 0.75 : 1)
            .animation(.spring(response: 0.26, dampingFraction: 0.7),
                       value: configuration.isPressed)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        SettingsButton {}
    }
}
