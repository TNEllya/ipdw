//
//  LyricsProvider.swift
//  ipdw
//
//  按「曲名 + 歌手 + 时长」从 LRCLIB 取同步歌词（免费、无需 API Key）。
//  LRCLIB 要求客户端带可识别的 User-Agent，并对请求限流；这里做了内存缓存，
//  同一首歌只查一次。查不到就返回 nil，由歌词页决定回退到手填歌词。
//

import Foundation
import Combine

struct LyricsMatch {
    let lines: [LyricLine]
    let synced: Bool
    let instrumental: Bool
}

final class LyricsProvider: ObservableObject {
    enum Status: Equatable {
        case idle
        case loading
        case synced
        case plain
        case instrumental
        case notFound
        case failed

        var text: String {
            switch self {
            case .idle:         return "等待匹配"
            case .loading:      return "正在匹配歌词…"
            case .synced:       return "LRCLIB 同步歌词"
            case .plain:        return "LRCLIB 纯文本 · 按歌曲时长均分"
            case .instrumental: return "纯音乐，没有歌词"
            case .notFound:     return "LRCLIB 未收录这首歌"
            case .failed:       return "歌词匹配失败 · 检查网络"
            }
        }
    }

    @Published private(set) var status: Status = .idle

    private enum Cached {
        case found(LyricsMatch)
        case missing
    }

    private var cache: [String: Cached] = [:]
    private let session: URLSession

    private static let userAgent = "ipdw/1.0 (https://github.com/TNEllya/ipdw)"

    init() {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 8
        configuration.timeoutIntervalForResource = 12
        session = URLSession(configuration: configuration)
    }

    /// 读取歌词。同一首歌的结果会缓存；调用方负责在 task 取消时丢弃结果。
    @MainActor
    func load(title: String, artist: String, album: String, duration: Double) async -> LyricsMatch? {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else {
            status = .idle
            return nil
        }

        let seconds = duration.isFinite ? Int(duration.rounded()) : 0
        let key = "\(cleanTitle)|\(artist)|\(seconds)"
        if let cached = cache[key] {
            switch cached {
            case .found(let match):
                status = match.instrumental ? .instrumental : (match.synced ? .synced : .plain)
                return match
            case .missing:
                status = .notFound
                return nil
            }
        }

        status = .loading
        do {
            let match = try await fetch(title: cleanTitle, artist: artist, album: album, duration: duration)
            if Task.isCancelled { return nil }
            if let match {
                cache[key] = .found(match)
                status = match.instrumental ? .instrumental : (match.synced ? .synced : .plain)
            } else {
                cache[key] = .missing
                status = .notFound
            }
            return match
        } catch is CancellationError {
            return nil
        } catch let error as URLError where error.code == .cancelled {
            return nil
        } catch {
            if Task.isCancelled { return nil }
            status = .failed
            return nil
        }
    }

    // MARK: - 请求

    private struct Track: Decodable {
        let id: Int?
        let trackName: String?
        let artistName: String?
        let albumName: String?
        let duration: Double?
        let instrumental: Bool?
        let plainLyrics: String?
        let syncedLyrics: String?
    }

    private func fetch(title: String, artist: String, album: String, duration: Double) async throws -> LyricsMatch? {
        // LRCLIB 的 /api/get 要求 duration 在 1–3600 秒之间；超出范围直接走搜索
        let usableDuration = duration >= 1 && duration <= 3600
        if !artist.isEmpty, usableDuration {
            if let direct = try await get(title: title, artist: artist, album: album, duration: duration) {
                return direct
            }
        }

        let results = try await search(title: title, artist: artist)
        guard !results.isEmpty else { return nil }

        let target = duration > 1 ? duration : 0
        let candidates = results.filter { $0.instrumental != true }
        guard !candidates.isEmpty else { return nil }

        // 优先选带同步歌词的版本，再按时长接近度挑；时长未知时取第一条同步歌词
        let best: Track?
        if target > 1 {
            best = candidates.min { a, b in
                let aSynced = a.syncedLyrics?.isEmpty == false
                let bSynced = b.syncedLyrics?.isEmpty == false
                if aSynced != bSynced { return aSynced && !bSynced }
                return abs((a.duration ?? 0) - target) < abs((b.duration ?? 0) - target)
            }
        } else {
            best = candidates.first { $0.syncedLyrics?.isEmpty == false } ?? candidates.first
        }

        guard let best else { return nil }
        return makeMatch(best, fallbackDuration: duration)
    }

    private func get(title: String, artist: String, album: String, duration: Double) async throws -> LyricsMatch? {
        let seconds = duration.isFinite ? max(1, Int(duration.rounded())) : 1
        var components = URLComponents(string: "https://lrclib.net/api/get")
        components?.queryItems = [
            URLQueryItem(name: "track_name", value: title),
            URLQueryItem(name: "artist_name", value: artist),
            URLQueryItem(name: "album_name", value: album),
            URLQueryItem(name: "duration", value: String(seconds))
        ]
        guard let url = components?.url else { return nil }

        let (data, response) = try await request(url)
        guard let http = response as? HTTPURLResponse else { return nil }
        if http.statusCode == 404 { return nil }
        guard (200..<300).contains(http.statusCode) else { return nil }

        let track = try JSONDecoder().decode(Track.self, from: data)
        return makeMatch(track, fallbackDuration: duration)
    }

    private func search(title: String, artist: String) async throws -> [Track] {
        var components = URLComponents(string: "https://lrclib.net/api/search")
        var items = [URLQueryItem(name: "track_name", value: title)]
        if !artist.isEmpty {
            items.append(URLQueryItem(name: "artist_name", value: artist))
        }
        components?.queryItems = items
        guard let url = components?.url else { return [] }

        let (data, response) = try await request(url)
        guard let http = response as? HTTPURLResponse else { return [] }
        if http.statusCode == 404 { return [] }
        guard (200..<300).contains(http.statusCode) else { throw URLError(.badServerResponse) }

        return try JSONDecoder().decode([Track].self, from: data)
    }

    private func request(_ url: URL) async throws -> (Data, URLResponse) {
        var request = URLRequest(url: url)
        request.timeoutInterval = 8
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return try await session.data(for: request)
    }

    // MARK: - 转换

    private func makeMatch(_ track: Track, fallbackDuration: Double) -> LyricsMatch? {
        if track.instrumental == true {
            return LyricsMatch(lines: [], synced: false, instrumental: true)
        }

        if let synced = track.syncedLyrics, !synced.isEmpty {
            let lines = LyricsParser.parse(synced)
            if !lines.isEmpty {
                return LyricsMatch(lines: lines, synced: true, instrumental: false)
            }
        }

        if let plain = track.plainLyrics, !plain.isEmpty {
            let lines = distribute(plain, duration: track.duration ?? fallbackDuration)
            if !lines.isEmpty {
                return LyricsMatch(lines: lines, synced: false, instrumental: false)
            }
        }

        return nil
    }

    /// LRCLIB 的纯文本歌词没有时间戳，按歌曲总时长平均铺开，至少能跟着进度走。
    private func distribute(_ text: String, duration: Double) -> [LyricLine] {
        let rows = text
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { String($0).trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        guard !rows.isEmpty else { return [] }

        let total = duration > 1 ? duration : Double(rows.count) * 4
        let step = total / Double(rows.count)
        return rows.enumerated().map { offset, row in
            LyricLine(id: offset, time: Double(offset) * step, text: row)
        }
    }
}
