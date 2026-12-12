//
//  LyricsPage.swift
//  ipdw
//
//  歌词页。默认跟随 iOS 自带「音乐」App（Apple Music）：读当前歌曲、歌手、时长与
//  播放进度，再从 LRCLIB 自动匹配 LRC 歌词。匹配不到、没授权或干脆没在播歌时，
//  退回设置里手填的歌词和本页自带时钟。
//

import SwiftUI
import Foundation
import MediaPlayer

struct LyricsPage: View {
    let config: Config
    /// 只有当前页可见时才跑计时器 / 请求媒体库权限
    let active: Bool

    @Environment(\.colorScheme) private var scheme

    @StateObject private var engine = LyricsEngine()
    @StateObject private var provider = LyricsProvider()
    @ObservedObject private var player = NowPlayingService.shared

    @State private var matched: [LyricLine] = []
    @State private var matchedKey = ""

    private var tint: Color { config.theme.tint(for: scheme) }
    private var follow: Bool { config.lyricsFollow }

    var body: some View {
        TimelineView(.periodic(from: Date(), by: active ? 0.5 : 3600)) { context in
            content(at: context.date)
        }
        .onAppear {
            engine.load(config.lyrics)
            player.setActive(active)
            if active {
                player.requestAccess()
            }
        }
        .onChange(of: active) { _, isActive in
            player.setActive(isActive)
            if isActive {
                player.requestAccess()
            }
        }
        .onChange(of: config.lyrics) { _, raw in
            engine.load(raw)
        }
        .task(id: matchKey) {
            await matchLyrics()
        }
    }

    // MARK: - 主体

    private func content(at date: Date) -> some View {
        let lines = activeLines
        let elapsed = elapsedTime(at: date)
        let current = currentIndex(in: lines, at: elapsed)

        return VStack(spacing: 0) {
            header(elapsed: elapsed)
                .padding(.horizontal, 34)
                .padding(.top, 22)

            lyricList(lines: lines, current: current)
                .frame(maxHeight: .infinity)

            footer(elapsed: elapsed)
                .padding(.horizontal, 34)
                .padding(.bottom, 26)
        }
    }

    private func header(elapsed: Double) -> some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(titleText)
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(1)
                Text(subtitleText)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(tint.opacity(0.42))
                    .lineLimit(1)
            }

            Spacer()

            Text(timeText(elapsed))
                .font(.system(size: 12, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(tint.opacity(0.42))
        }
        .foregroundStyle(tint)
    }

    private func lyricList(lines: [LyricLine], current: Int) -> some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 16) {
                    if lines.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(emptyTitle)
                                .font(.system(size: 14, weight: .semibold))
                            Text(emptyHint)
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundStyle(tint.opacity(0.38))
                        .padding(.top, 30)
                    } else {
                        ForEach(lines) { line in
                            Text(line.text.isEmpty ? "·" : line.text)
                                .font(.system(size: line.id == current ? 30 : 20,
                                              weight: line.id == current ? .semibold : .regular))
                                .foregroundStyle(tint.opacity(line.id == current ? 0.95 : 0.28))
                                .blur(radius: line.id == current ? 0 : 0.4)
                                .lineLimit(2)
                                .id(line.id)
                                .animation(.spring(response: 0.5, dampingFraction: 0.85), value: current)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 34)
                .padding(.vertical, 40)
            }
            .scrollIndicators(.hidden)
            .onChange(of: current) { _, index in
                guard index >= 0 else { return }
                withAnimation(.spring(response: 0.55, dampingFraction: 0.9)) {
                    proxy.scrollTo(index, anchor: .center)
                }
            }
        }
    }

    private func footer(elapsed: Double) -> some View {
        VStack(spacing: 10) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(tint.opacity(0.12))
                    Capsule()
                        .fill(tint.opacity(0.55))
                        .frame(width: progress(elapsed) * geo.size.width)
                }
            }
            .frame(height: 3)
            .animation(.linear(duration: 0.5), value: elapsed)

            HStack(spacing: 12) {
                if follow && player.hasTrack {
                    controlButton("backward.fill") { player.previous() }
                    controlButton(player.isPlaying ? "pause.fill" : "play.fill") {
                        player.togglePlayPause()
                    }
                    controlButton("forward.fill") { player.next() }
                } else {
                    controlButton(engine.isRunning ? "pause.fill" : "play.fill") {
                        engine.toggle()
                    }
                    controlButton("arrow.counterclockwise") {
                        engine.reset()
                    }
                }

                Spacer()

                Text(statusText)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(tint.opacity(0.30))
                    .lineLimit(1)
            }
            .foregroundStyle(tint.opacity(0.70))
        }
    }

    private func controlButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button {
            action()
            Haptics.light()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .frame(width: 34, height: 26)
        }
        .buttonStyle(.plain)
    }

    // MARK: - 匹配

    /// 曲目一变就重新匹配；播放进度变化不会改变这个 key。
    private var matchKey: String {
        guard active else { return "inactive" }
        guard follow, player.hasTrack else { return "manual" }
        let seconds = player.duration.isFinite ? Int(player.duration.rounded()) : 0
        return "\(player.title)|\(player.artist)|\(seconds)"
    }

    @MainActor
    private func matchLyrics() async {
        guard active else { return }
        let key = matchKey
        guard follow, player.hasTrack else {
            matched = []
            matchedKey = key
            return
        }

        // 换歌时先清掉上一首的歌词，避免新歌开头短暂显示旧歌词
        if key != matchedKey {
            matched = []
            matchedKey = key
        }

        let result = await provider.load(title: player.title,
                                         artist: player.artist,
                                         album: player.album,
                                         duration: player.duration)
        guard !Task.isCancelled, key == matchKey else { return }
        matched = result?.lines ?? []
    }

    // MARK: - 计算

    private var activeLines: [LyricLine] {
        if follow, player.hasTrack {
            if provider.status == .instrumental { return [] }
            if !matched.isEmpty { return matched }
        }
        return engine.lines
    }

    private func elapsedTime(at date: Date) -> Double {
        if follow, player.hasTrack {
            return player.elapsed
        }
        return engine.elapsed(at: date)
    }

    private func currentIndex(in lines: [LyricLine], at time: Double) -> Int {
        guard !lines.isEmpty else { return -1 }
        var index = -1
        for (offset, line) in lines.enumerated() {
            if line.time <= time + 0.15 {
                index = offset
            } else {
                break
            }
        }
        return index
    }

    private var totalDuration: Double {
        if follow, player.hasTrack, player.duration > 0 {
            return player.duration
        }
        if let last = activeLines.last {
            return max(last.time + 4, 1)
        }
        return max(engine.totalDuration, 1)
    }

    private func progress(_ elapsed: Double) -> CGFloat {
        guard totalDuration > 0 else { return 0 }
        return CGFloat(max(0, min(1, elapsed / totalDuration)))
    }

    private func timeText(_ elapsed: Double) -> String {
        let total = Int(max(elapsed, 0))
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    private var titleText: String {
        if follow, player.hasTrack { return player.title }
        return "歌词"
    }

    private var subtitleText: String {
        if follow, player.hasTrack {
            if !player.artist.isEmpty { return player.artist }
            if !player.album.isEmpty { return player.album }
            return "正在播放"
        }
        return engine.lines.isEmpty ? "未填歌词" : "已载入 \(engine.lines.count) 行"
    }

    private var statusText: String {
        if !follow {
            return engine.isRunning ? "手动歌词 · 跟随中" : "手动歌词 · 点播放开始"
        }

        if !player.hasTrack {
            switch player.authorization {
            case .denied, .restricted:
                return "未授权读取媒体库 · 去系统设置里允许"
            default:
                return "在「音乐」App 里播放一首歌"
            }
        }

        if provider.status == .instrumental {
            return "纯音乐，没有歌词"
        }
        if matched.isEmpty, !engine.lines.isEmpty {
            return "\(provider.status.text) · 显示手填歌词"
        }
        return provider.status.text
    }

    private var emptyTitle: String {
        if follow, player.hasTrack, provider.status == .loading {
            return "正在匹配歌词…"
        }
        if follow, player.hasTrack, provider.status == .instrumental {
            return "纯音乐"
        }
        if follow, player.hasTrack {
            return "没有匹配到歌词"
        }
        return "还没有歌词"
    }

    private var emptyHint: String {
        if follow, player.hasTrack, provider.status == .instrumental {
            return "LRCLIB 把这首歌标记为纯音乐，没有歌词可显示。"
        }
        if follow, player.hasTrack, provider.status == .failed {
            return "网络异常，歌词没取到。可以重试，或在设置里贴一份 LRC 兜底。"
        }
        if follow, player.hasTrack {
            return "LRCLIB 没有收录这首歌。可以在设置里贴一份 LRC，作为这首歌的兜底。"
        }
        return "去设置里粘贴 LRC（带 [mm:ss] 会逐句同步），或者纯文本按每行 4 秒推进。"
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        LyricsPage(config: Config(), active: true)
    }
    .preferredColorScheme(.dark)
}
