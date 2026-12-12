//
//  SettingsSheet.swift
//  ipdw
//
//  设置页。所有改动即时生效、即时落盘。
//

import SwiftUI
import PhotosUI
import UIKit

struct SettingsSheet: View {
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var banners: BannerCenter
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var photoItem: PhotosPickerItem?
    @State private var weatherQuery = ""
    @ObservedObject private var weather = WeatherService.shared

    var body: some View {
        NavigationStack {
            Form {
                appearanceSection
                pageSection
                clockSections
                widgetSection
                photoSection
                lyricSection
                weatherSection
                awakeSection
                screenSection
                worldClockSection
                notificationSection

                Section {
                    Button("恢复默认设置") {
                        settings.reset()
                    }
                } footer: {
                    Text("真正的「息屏常亮」由系统控制，第三方 App 只能保证前台显示时不自动锁定。建议把「设置 → 显示与亮度 → 自动锁定」改为「永不」；如需把本 App 常驻成待机界面，可在「辅助功能 → 引导式访问」里锁定它。")
                }
            }
            .navigationTitle("待机显示")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let name = PhotoStore.save(data) {
                    await MainActor.run {
                        settings.config.photoName = name
                        photoItem = nil
                    }
                }
            }
        }
    }

    // MARK: - 各分区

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

    private var pageSection: some View {
        Section {
            Picker("页面", selection: $settings.config.page) {
                ForEach(PageKind.allCases) { kind in
                    Text(kind.title).tag(kind)
                }
            }
            .pickerStyle(.segmented)

            Toggle("显示页码点", isOn: $settings.config.showPageDots)
        } header: {
            Text("待机页面")
        } footer: {
            Text("待机界面左右滑切换四种页面：时钟、小组件、照片、歌词。底部小点表示当前位置。")
        }
    }

    @ViewBuilder
    private var clockSections: some View {
        Section("时钟") {
            Picker("表盘", selection: $settings.config.face) {
                ForEach(ClockFace.allCases) { face in
                    Text(face.title).tag(face)
                }
            }
            .pickerStyle(.segmented)
        }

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

        Section("显示") {
            Toggle("显示秒", isOn: $settings.config.showSeconds)
            Toggle("24 小时制", isOn: $settings.config.use24Hour)
            Toggle("显示日期", isOn: $settings.config.showDate)
            Toggle("显示星期", isOn: $settings.config.showWeekday)
            Toggle("显示电量", isOn: $settings.config.showBattery)
        }
    }

    private var widgetSection: some View {
        Section {
            Picker("左栏", selection: $settings.config.widgetLeft) {
                ForEach(Array(WidgetColumn.left.slots.enumerated()), id: \.offset) { offset, slot in
                    Text(slot.title).tag(offset)
                }
            }

            Picker("右栏", selection: $settings.config.widgetRight) {
                ForEach(Array(WidgetColumn.right.slots.enumerated()), id: \.offset) { offset, slot in
                    Text(slot.title).tag(offset)
                }
            }
        } header: {
            Text("小组件")
        } footer: {
            Text("小组件页左右两栏各自独立：在屏幕上按住左半边或右半边上下滑，只会切换那一栏的组件。这里选的是进入时各栏停在哪一个。")
        }
    }

    private var photoSection: some View {
        Section {
            PhotosPicker(selection: $photoItem, matching: .images) {
                HStack {
                    Text(settings.config.photoName == nil ? "选择照片" : "更换照片")
                    Spacer()
                    Image(systemName: "photo")
                        .foregroundStyle(.secondary)
                }
            }

            if let image = PhotoStore.load(settings.config.photoName) {
                HStack(spacing: 12) {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 92, height: 54)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                    Text("照片已保存到本地，原图不会被改动")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)

                Button("移除照片", role: .destructive) {
                    PhotoStore.remove(settings.config.photoName)
                    settings.config.photoName = nil
                }
            }
        } header: {
            Text("照片")
        } footer: {
            Text("用系统相册选择器读取，不需要相册权限，也不会把照片上传到任何地方。照片同时用于照片页和「单一图片」小组件。")
        }
    }

    private var lyricSection: some View {
        Section {
            Toggle(isOn: $settings.config.lyricsFollow) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("跟随系统播放器")
                    Text("Apple Music 播放时自动匹配歌词")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            TextEditor(text: $settings.config.lyrics)
                .font(.system(size: 12, design: .monospaced))
                .frame(minHeight: 150)
                .scrollContentBackground(.hidden)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            HStack {
                Button("载入示例") {
                    settings.config.lyrics = Self.sampleLyrics
                }
                Spacer()
                Text("\(LyricsParser.parse(settings.config.lyrics).count) 行")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("歌词")
        } footer: {
            Text("跟随模式直接读 iOS 自带「音乐」App 的当前歌曲、歌手、时长和播放进度，并按这些信息从 LRCLIB 自动匹配 LRC 歌词；匹配不到时退回下面手填的歌词。只支持 Apple Music——Spotify、网易云等第三方播放器不经过系统接口，读不到。首次使用会请求媒体库权限。")
        }
    }

    private var weatherSection: some View {
        Section {
            HStack {
                TextField("城市，例如 上海 / Tokyo", text: $weatherQuery)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .onSubmit { searchWeather() }
                Button("搜索") { searchWeather() }
                    .disabled(weatherQuery.trimmingCharacters(in: .whitespaces).isEmpty || weather.isSearching)
            }

            if weather.isSearching {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("搜索中…").foregroundStyle(.secondary)
                }
            }

            ForEach(weather.places) { place in
                Button {
                    apply(place)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(place.name)
                            if !place.subtitle.isEmpty {
                                Text(place.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        if isCurrent(place) {
                            Image(systemName: "checkmark")
                                .foregroundStyle(.tint)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .foregroundStyle(.primary)
            }

            HStack {
                Text("当前城市")
                Spacer()
                Text(settings.config.weatherPlace)
                    .foregroundStyle(.secondary)
            }

            Button {
                refreshWeather()
            } label: {
                Text(weather.isLoading ? "正在刷新…" : "刷新天气")
            }
            .disabled(weather.isLoading)

            if let snapshot = weather.snapshot {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(snapshot.place) · \(snapshot.condition.text) \(snapshot.temperatureText)")
                    Spacer()
                    Text(snapshot.updated.formatted(date: .omitted, time: .shortened))
                        .foregroundStyle(.secondary)
                }
                .font(.footnote)
            }

            if let error = weather.errorText {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if let error = weather.searchError {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("天气")
        } footer: {
            Text("数据来自 Open-Meteo（免费、不需要 API Key）。搜索城市后点选结果即可切换，待机界面每 15 分钟自动更新一次；断网时保留上一次的数据，重启也不会丢。")
        }
    }

    private func searchWeather() {
        let query = weatherQuery
        Task { await weather.search(query) }
    }

    private func apply(_ place: WeatherPlace) {
        settings.config.weatherPlace = place.name
        settings.config.weatherLatitude = place.latitude
        settings.config.weatherLongitude = place.longitude
        Haptics.light()
        Task {
            await weather.refresh(place: place.name,
                                  latitude: place.latitude,
                                  longitude: place.longitude,
                                  force: true)
        }
    }

    private func isCurrent(_ place: WeatherPlace) -> Bool {
        abs(settings.config.weatherLatitude - place.latitude) < 0.02
            && abs(settings.config.weatherLongitude - place.longitude) < 0.02
    }

    private func refreshWeather() {
        Task {
            await weather.refresh(place: settings.config.weatherPlace,
                                  latitude: settings.config.weatherLatitude,
                                  longitude: settings.config.weatherLongitude,
                                  force: true)
        }
    }

    private var awakeSection: some View {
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

    private var screenSection: some View {
        Section {
            HStack {
                Text("暗化")
                Slider(value: $settings.config.dimOpacity, in: 0...0.85)
                Text("\(Int(settings.config.dimOpacity * 100))%")
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: 42, alignment: .trailing)
            }

            HStack {
                Text("字号")
                Slider(value: $settings.config.scale, in: 0.7...1.3)
                Text(settings.config.scale < 0.95 ? "小" : (settings.config.scale > 1.1 ? "大" : "标准"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(width: 42, alignment: .trailing)
            }

            Toggle(isOn: $settings.config.oledGuard) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("OLED 防烧屏")
                    Text("极缓慢的位移、缩放与亮度呼吸")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("护屏")
        } footer: {
            Text("每 50 秒整体漂移不超过 3pt，另有 0.6% 缩放与 4.5% 亮度呼吸，肉眼几乎察觉不到，但固定像素不会被长期点亮。长时间待机建议保持开启。")
        }
    }

    private var worldClockSection: some View {
        Section("世界时钟（最多 4 个）") {
            ForEach(CityCatalog.all) { city in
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
        }
    }

    private var notificationSection: some View {
        Section {
            Toggle("显示通知横幅", isOn: $settings.config.showBanners)

            Button("演示：一条通知") {
                banners.sendLocalNotification(source: "通知")
            }

            Button("演示：一条信息") {
                banners.sendLocalNotification(source: "信息")
            }

            Text(banners.authorized ? "通知权限：已允许" : "通知权限：未允许（横幅仍可用应用内消息）")
                .font(.footnote)
                .foregroundStyle(.secondary)
        } header: {
            Text("通知与信息")
        } footer: {
            Text("iOS 不允许第三方 App 读取其他 App 的通知或短信，所以这里做的是「本 App 自己的通知 + 应用内消息」：系统通知在前台会转成顶部横幅，App 内任何模块也可以直接调用 BannerCenter.push() 弹一条。横幅 4.5 秒自动收起，点一下或上滑可立刻关掉。")
        }
    }

    // MARK: - 小部件

    private func themeSwatch(_ theme: ClockTheme) -> some View {
        Button {
            settings.config.theme = theme
            Haptics.selection()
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

    private static let sampleLyrics = """
    [00:00.00]ipdw · 待机显示
    [00:04.50]左右滑动切换页面
    [00:09.00]上下滑动切换小组件排列
    [00:13.50]点播放开始跟词
    [00:18.00]这里可以贴你自己的 LRC
    """
}

#Preview {
    SettingsSheet()
        .environmentObject(SettingsStore())
        .environmentObject(BannerCenter.shared)
}
