//
//  NowPlaying.swift
//  ipdw
//
//  直接读 iOS 自带「音乐」App 的播放状态（MPMusicPlayerController.systemMusicPlayer）。
//  这是系统公开支持的路径：system player 会接管 Music App 的 Now Playing item、
//  播放进度与播放状态，也能反向控制播放 / 暂停 / 上一首 / 下一首。
//
//  平台边界：
//  - 只对 Apple Music（内置 Music App）有效。Spotify、网易云等第三方播放器
//    不经过 systemMusicPlayer，读不到，也不要去读 MPNowPlayingInfoCenter——
//    那个 API 是给 App 写自己的 Now Playing 信息用的，读别家不可靠。
//  - 访问 nowPlayingItem 属于媒体库隐私，需要 Info.plist 里的
//    NSAppleMusicUsageDescription，并在运行时请求 MPMediaLibrary 授权。
//

import Foundation
import Combine
import MediaPlayer

final class NowPlayingService: NSObject, ObservableObject {
    static let shared = NowPlayingService()

    @Published private(set) var title: String = ""
    @Published private(set) var artist: String = ""
    @Published private(set) var album: String = ""
    @Published private(set) var duration: Double = 0
    @Published private(set) var elapsed: Double = 0
    @Published private(set) var isPlaying: Bool = false
    @Published private(set) var authorization: MPMediaLibraryAuthorizationStatus = MPMediaLibrary.authorizationStatus()

    private let player = MPMusicPlayerController.systemMusicPlayer
    private var timer: Timer?
    private var started = false
    private var isActive = false
    private var requesting = false
    private var sampleDate = Date()
    private var sampleElapsed: Double = 0
    private var tickCount = 0

    var hasTrack: Bool { !title.isEmpty }

    // MARK: - 生命周期

    /// 只建立观察，不主动弹权限框；权限在歌词页真正显示时再请求。
    func start() {
        guard !started else { return }
        started = true

        authorization = MPMediaLibrary.authorizationStatus()

        let center = NotificationCenter.default
        center.addObserver(self,
                           selector: #selector(handlePlayerChange(_:)),
                           name: Notification.Name("MPMusicPlayerControllerNowPlayingItemDidChangeNotification"),
                           object: nil)
        center.addObserver(self,
                           selector: #selector(handlePlayerChange(_:)),
                           name: Notification.Name("MPMusicPlayerControllerPlaybackStateDidChangeNotification"),
                           object: nil)
        player.beginGeneratingPlaybackNotifications()

        pull()
    }

    /// 歌词页进入 / 离开时调用：只在页面上跑 0.5 秒计时器。
    func setActive(_ active: Bool) {
        if active {
            start()
            isActive = true
            startTimer()
            pull()
        } else {
            isActive = false
            stopTimer()
        }
    }

    /// 真正请求媒体库权限。已授权 / 已拒绝时只刷新状态，不重复弹框。
    func requestAccess() {
        let status = MPMediaLibrary.authorizationStatus()
        authorization = status
        guard status == .notDetermined, !requesting else {
            pull()
            return
        }

        requesting = true
        MPMediaLibrary.requestAuthorization { [weak self] newStatus in
            DispatchQueue.main.async {
                self?.requesting = false
                self?.authorization = newStatus
                self?.pull()
            }
        }
    }

    private func startTimer() {
        guard timer == nil else { return }
        let timer = Timer(timeInterval: 0.5, target: self, selector: #selector(tick(_:)), userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    deinit {
        stopTimer()
        player.endGeneratingPlaybackNotifications()
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - 读取

    @objc private func handlePlayerChange(_ notification: Notification) {
        guard isActive else { return }
        pull()
    }

    @objc private func tick(_ timer: Timer) {
        guard isActive else { return }
        tickCount += 1
        if tickCount % 4 == 0 {
            pull()          // 每 2 秒和系统对一次表，纠正累计漂移
        } else {
            elapsed = currentElapsed()
        }
    }

    private func pull() {
        // MPMusicPlayerController 只能在主线程使用；通知回调不保证线程
        guard Thread.isMainThread else {
            DispatchQueue.main.async { [weak self] in self?.pull() }
            return
        }

        let item = player.nowPlayingItem
        title = item?.title ?? ""
        artist = item?.artist ?? ""
        album = item?.albumTitle ?? ""
        let rawDuration = item?.playbackDuration ?? 0
        duration = rawDuration.isFinite ? max(0, rawDuration) : 0
        isPlaying = player.playbackState == .playing
        let rawTime = player.currentPlaybackTime
        sampleElapsed = rawTime.isFinite ? max(0, rawTime) : 0
        sampleDate = Date()
        elapsed = currentElapsed()
    }

    private func currentElapsed() -> Double {
        let raw = sampleElapsed + (isPlaying ? Date().timeIntervalSince(sampleDate) : 0)
        let clamped = max(0, raw)
        return duration > 0 ? min(clamped, duration) : clamped
    }

    // MARK: - 控制

    func togglePlayPause() {
        if player.playbackState == .playing {
            player.pause()
        } else {
            player.play()
        }
        settle()
    }

    func next() {
        player.skipToNextItem()
        settle()
    }

    func previous() {
        player.skipToPreviousItem()
        settle()
    }

    func refresh() {
        pull()
    }

    private func settle() {
        // 系统状态不是同步更新的，稍等一拍再读
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            self?.pull()
        }
    }
}
