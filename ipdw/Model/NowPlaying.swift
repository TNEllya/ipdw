//
//  NowPlaying.swift
//  ipdw
//
//  读取系统「正在播放」信息，用来给歌词页显示曲名 / 歌手 / 进度。
//  注意：iOS 只允许读到自己 App 或 Apple Music 的 nowPlayingInfo，
//  第三方音乐 App（Spotify / 网易云等）通常读不到，这时会退回歌词页自带的时钟。
//

import Foundation
import Combine
import MediaPlayer

final class NowPlaying: ObservableObject {
    @Published private(set) var title: String = ""
    @Published private(set) var artist: String = ""
    @Published private(set) var duration: Double = 0
    @Published private(set) var elapsed: Double = 0
    @Published private(set) var isPlaying: Bool = false

    var hasTrack: Bool { !title.isEmpty }

    func refresh() {
        guard let info = MPNowPlayingInfoCenter.default().nowPlayingInfo else {
            if !title.isEmpty || duration > 0 {
                title = ""
                artist = ""
                duration = 0
                elapsed = 0
                isPlaying = false
            }
            return
        }

        title = info[MPMediaItemPropertyTitle] as? String ?? ""
        artist = info[MPMediaItemPropertyArtist] as? String ?? ""
        duration = info[MPMediaItemPropertyPlaybackDuration] as? Double ?? 0
        elapsed = info[MPNowPlayingInfoPropertyElapsedPlaybackTime] as? Double ?? 0
        let rate = info[MPNowPlayingInfoPropertyPlaybackRate] as? Double ?? 0
        isPlaying = rate > 0
    }
}
