//
//  BurnInGuard.swift
//  ipdw
//
//  OLED 防烧屏：三组幅度极小的持续变化，肉眼几乎察觉不到，但足以让固定像素不再被长期点亮。
//
//  1. 位移：每 50 秒一步的伪随机游走，最大值 ±3pt，步间 2 秒线性过渡
//  2. 缩放：180 秒一个周期的 0.6% 呼吸
//  3. 亮度：150 秒一个周期、最深 4.5% 的余弦呼吸（首尾平滑，不会闪）
//

import CoreGraphics
import Foundation

enum BurnInGuard {
    /// 每一步的时长
    static let stepSeconds: Double = 50
    /// 最大位移（pt）
    static let maxOffset: CGFloat = 3
    /// 最大缩放偏差
    static let maxScaleDelta: CGFloat = 0.006
    /// 呼吸到最暗时的整体不透明度
    static let minOpacity: Double = 0.955

    /// 当前时刻的位移
    static func offset(at date: Date) -> CGSize {
        let raw = date.timeIntervalSince1970 / stepSeconds
        let step = Int(raw)
        let frac = raw - Double(step)
        // 步与步之间用 2 秒过渡，其余时间保持不动，避免持续的像素抖动
        let ease = min(1, frac * stepSeconds / 2)
        let from = point(step)
        let to = point(step + 1)
        return CGSize(
            width: from.width + (to.width - from.width) * CGFloat(ease),
            height: from.height + (to.height - from.height) * CGFloat(ease)
        )
    }

    /// 当前时刻的缩放系数（1 ± 0.006）
    static func scale(at date: Date) -> CGFloat {
        let phase = date.timeIntervalSince1970 / 180 * 2 * .pi
        return 1 + maxScaleDelta * CGFloat(sin(phase))
    }

    /// 当前时刻的整体不透明度（0.955 ... 1.0）
    static func opacity(at date: Date) -> Double {
        let phase = date.timeIntervalSince1970 / 150 * 2 * .pi
        let wave = (cos(phase) + 1) / 2
        return minOpacity + (1 - minOpacity) * wave
    }

    /// 用步号做确定性哈希，保证同一秒内渲染结果一致、重启后也不会跳
    private static func point(_ step: Int) -> CGSize {
        let h = hash(step)
        let dx = CGFloat(h & 0xFF) / 255
        let dy = CGFloat((h >> 8) & 0xFF) / 255
        return CGSize(
            width: (dx * 2 - 1) * maxOffset,
            height: (dy * 2 - 1) * maxOffset
        )
    }

    private static func hash(_ value: Int) -> UInt64 {
        var x = UInt64(bitPattern: Int64(value)) &+ 0x9E37_79B9_7F4A_7C15
        x ^= x >> 30
        x = x &* 0xBF58_476D_1CE4_E5B9
        x ^= x >> 27
        x = x &* 0x94D0_49BB_1331_11EB
        x ^= x >> 31
        return x
    }
}
