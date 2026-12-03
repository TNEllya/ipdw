//
//  SettingsSheet.swift
//  ipdw
//
//  设置页。所有改动即时生效、即时落盘。
//  注意：body 里如果直接铺开整张 Form，Swift 类型检查会超时
//  （Xcode 16.4 实测：SettingsSheet.swift:15:25 unable to type-check in reasonable time），
//  所以每个 Section 都拆成独立的 @ViewBuilder 子视图。
//

import SwiftUI

struct SettingsSheet: View {
    @EnvironmentObject private var settings: SettingsStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        NavigationStack {
            Form {
                appearanceSection
                faceSection
                themeSection
                displaySection
                keepAwakeSection
                visualSection
                worldSection
                resetSection
            }
            .navigationTitle("待机显示")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    // MARK: - 外观

    @ViewBuilder
    private var appearanceSection: some View {
        Section {
            Picker("外观", selection: $settings.config.appearance) {
                ForEach(Appearance.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
        } header: {
            Text("外观")
        } footer: {
            Text("「跟随系统」会跟着 iPhone 的深色模式与日落时间自动切换。深色模式背景为纯黑，OLED 更省电；浅色模式背景接近白色，耗电明显更高。")
        }
    }

    // MARK: - 表盘

    @ViewBuilder
    private var faceSection: some View {
        Section("表盘") {
            Picker("表盘", selection: $settings.config.face) {
                ForEach(ClockFace.allCases) { face in
                    Text(face.title).tag(face)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    // MARK: - 配色

    @ViewBuilder
    private var themeSection: some View {
        Section("配色") {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 62), spacing: 14)],
                spacing: 14
            ) {
                ForEach(ClockTheme.allCases) { theme in
                    themeSwatch(theme)
                }
            }
            .padding(.vertical, 6)
        }
    }

    // MARK: - 显示

    @ViewBuilder
    private var displaySection: some View {
        Section("显示") {
            Toggle("显示秒", isOn: $settings.config.showSeconds)
            Toggle("24 小时制", isOn: $settings.config.use24Hour)
            Toggle("显示日期", isOn: $settings.config.showDate)
            Toggle("显示星期", isOn: $settings.config.showWeekday)
            Toggle("显示电量", isOn: $settings.config.showBattery)
        }
    }

    // MARK: - 常亮

    @ViewBuilder
    private var keepAwakeSection: some View {
        Section {
            Toggle(isOn: $settings.config.keepAwake) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("长期显示不休眠")
                    Text("关闭后按系统自动锁定熄屏")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("常亮")
        } footer: {
            Text("开启后 App 在前台时不自动熄屏（isIdleTimerDisabled）。退到后台或锁屏仍会被系统挂起，这是第三方 App 的硬限制。长期开启建议插电使用。")
        }
    }

    // MARK: - 护屏

    @ViewBuilder
    private var visualSection: some View {
        Section {
            dimRow
            scaleRow
            oledToggle
        } header: {
            Text("护屏")
        } footer: {
            Text("每 50 秒整体漂移不超过 3pt，另有 0.6% 缩放与 4.5% 亮度呼吸，肉眼几乎察觉不到，但固定像素不会被长期点亮。长时间待机建议保持开启。")
        }
    }

    private var dimRow: some View {
        HStack {
            Text("暗化")
            Slider(value: $settings.config.dimOpacity, in: 0...0.85)
            Text(dimLabel)
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 42, alignment: .trailing)
        }
    }

    private var dimLabel: String {
        "\(Int(settings.config.dimOpacity * 100))%"
    }

    private var scaleRow: some View {
        HStack {
            Text("字号")
            Slider(value: $settings.config.scale, in: 0.7...1.3)
            Text(scaleLabel)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(width: 42, alignment: .trailing)
        }
    }

    private var scaleLabel: String {
        if settings.config.scale < 0.95 { return "小" }
        if settings.config.scale > 1.10 { return "大" }
        return "标准"
    }

    private var oledToggle: some View {
        Toggle(isOn: $settings.config.oledGuard) {
            VStack(alignment: .leading, spacing: 2) {
                Text("OLED 防烧屏")
                Text("极缓慢的位移、缩放与亮度呼吸")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - 世界时钟

    @ViewBuilder
    private var worldSection: some View {
        Section("世界时钟（最多 4 个）") {
            ForEach(CityCatalog.all) { city in
                cityRow(city)
            }
        }
    }

    private func cityRow(_ city: City) -> some View {
        Button {
            toggleCity(city.id)
        } label: {
            HStack {
                Text(city.title).foregroundStyle(.primary)
                Spacer()
                if settings.config.worldCities.contains(city.id) {
                    Image(systemName: "checkmark")
                        .foregroundStyle(.tint)
                }
            }
        }
    }

    // MARK: - 重置

    @ViewBuilder
    private var resetSection: some View {
        Section {
            Button("恢复默认设置") {
                settings.reset()
            }
        } footer: {
            Text("真正的「息屏常亮」由系统控制，第三方 App 只能保证前台显示时不自动锁定。建议把「设置 → 显示与亮度 → 自动锁定」改为「永不」；如需把本 App 常驻成待机界面，可在「辅助功能 → 引导式访问」里锁定它。")
        }
    }

    // MARK: - 部件

    private func themeSwatch(_ theme: ClockTheme) -> some View {
        Button {
            settings.config.theme = theme
        } label: {
            VStack(spacing: 6) {
                Circle()
                    .fill(theme.tint(for: scheme))
                    .frame(width: 30, height: 30)
                    .overlay(
                        Circle()
                            .strokeBorder(Palette.primary(scheme).opacity(0.9), lineWidth: 2)
                            .opacity(settings.config.theme == theme ? 1 : 0)
                            .padding(-4)
                    )

                Text(theme.title)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private func toggleCity(_ id: String) {
        var list = settings.config.worldCities
        if let index = list.firstIndex(of: id) {
            list.remove(at: index)
        } else {
            guard list.count < 4 else { return }
            list.append(id)
        }
        settings.config.worldCities = list
    }
}

#Preview {
    SettingsSheet()
        .environmentObject(SettingsStore())
}
