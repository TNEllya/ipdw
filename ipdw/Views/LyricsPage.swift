//
//  LyricsPage.swift
//  ipdw
//
//  歌词页：LRC 歌词 + 自带播放时钟，随行高亮并自动滚动。
//  如果系统能读到「正在播放」，顶部会显示曲名 / 歌手，进度优先用系统时间。
//

import SwiftUI
import Combine

struct LyricsPage: View {
    let config: Config

    @Environment(\.colorScheme) private var scheme

    @StateObject private var engine = LyricsEngine()
    @StateObject private var nowPlaying = NowPlaying()

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var tint: Color { config.theme.tint(for: scheme) }

    var body: some View {
        TimelineView(.periodic(from: Date(), by: 1)) { context in
            content(at: context.date)
        }
        .onAppear {
            engine.load(config.lyrics)
            nowPlaying.refresh()
        }
        .onChange(of: config.lyrics) { _, raw in
            engine.load(raw)
        }
        .onReceive(ticker) { _ in
            nowPlaying.refresh()
        }
    }

    // MARK: - 主体

    private func content(at date: Date) -> some View {
        let current = engine.currentIndex(at: date)
        let elapsed = elapsedTime(at: date)

        return VStack(spacing: 0) {
            header(elapsed: elapsed)
                .padding(.horizontal, 34)
                .padding(.top, 22)

            lyricList(current: current)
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

    private func lyricList(current: Int) -> some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 16) {
                    if engine.lines.isEmpty {
                        Text("还没有歌词。\n去设置里粘贴 LRC（带 [mm:ss] 会逐句同步），或者纯文本按每行 4 秒推进。")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(tint.opacity(0.38))
                            .padding(.top, 30)
                    } else {
                        ForEach(engine.lines) { line in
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
            .animation(.linear(duration: 1), value: elapsed)

            HStack(spacing: 12) {
                Button {
                    engine.toggle()
                    Haptics.light()
                } label: {
                    Image(systemName: engine.isRunning ? "pause.fill" : "play.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(width: 34, height: 26)
                }
                .buttonStyle(.plain)

                Button {
                    engine.reset()
                    Haptics.light()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(width: 34, height: 26)
                }
                .buttonStyle(.plain)

                Spacer()

                Text(engine.isRunning ? "跟随中" : "点播放开始跟词")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(tint.opacity(0.30))
            }
            .foregroundStyle(tint.opacity(0.70))
        }
    }

    // MARK: - 计算

    private func elapsedTime(at date: Date) -> Double {
        if nowPlaying.hasTrack, nowPlaying.elapsed > 0 {
            return nowPlaying.elapsed
        }
        return engine.elapsed(at: date)
    }

    private func progress(_ elapsed: Double) -> CGFloat {
        let total = nowPlaying.hasTrack && nowPlaying.duration > 0
            ? nowPlaying.duration
            : engine.totalDuration
        guard total > 0 else { return 0 }
        return CGFloat(max(0, min(1, elapsed / total)))
    }

    private func timeText(_ elapsed: Double) -> String {
        let total = Int(max(elapsed, 0))
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    private var titleText: String {
        nowPlaying.hasTrack ? nowPlaying.title : "歌词"
    }

    private var subtitleText: String {
        if nowPlaying.hasTrack {
            return nowPlaying.artist.isEmpty ? "正在播放" : nowPlaying.artist
        }
        return engine.lines.isEmpty ? "未填歌词" : "已载入 \(engine.lines.count) 行"
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        LyricsPage(config: Config())
    }
    .preferredColorScheme(.dark)
}
