//
//  ControlBar.swift
//  ipdw
//
//  隐藏式控制条：点一下屏幕出现，6 秒后自动收起。
//  每个按钮都带按下缩放 + 触感反馈。
//

import SwiftUI

struct ControlBar: View {
    @EnvironmentObject private var settings: SettingsStore
    @Environment(\.colorScheme) private var scheme

    @Binding var showSettings: Bool
    let onCycleFace: () -> Void

    var body: some View {
        HStack(spacing: 22) {
            barButton(settings.config.page.symbol, "切换页面") {
                settings.cyclePage()
                Haptics.selection()
            }

            barButton(settings.config.face.symbol, "换表盘") {
                onCycleFace()
                Haptics.selection()
            }

            barButton(settings.config.showSeconds ? "timer" : "circle.dashed", "显示秒") {
                settings.config.showSeconds.toggle()
                Haptics.light()
            }

            barButton("clock", settings.config.use24Hour ? "24 小时制" : "12 小时制") {
                settings.config.use24Hour.toggle()
                Haptics.light()
            }

            barButton("slider.horizontal.3", "设置") {
                showSettings = true
                Haptics.soft()
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 13)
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
                .font(.system(size: 18, weight: .semibold))
                .frame(width: 30, height: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableIconStyle())
        .foregroundStyle(Palette.primary(scheme).opacity(0.85))
        .accessibilityLabel(title)
    }
}

/// 按下时轻微缩小，松开回弹：60Hz 下就是很自然的「按到了」
struct PressableIconStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.86 : 1)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .animation(.spring(response: 0.24, dampingFraction: 0.62),
                       value: configuration.isPressed)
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
