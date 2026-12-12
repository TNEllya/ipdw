//
//  AxisArbiter.swift
//  ipdw
//
//  手势轴仲裁：水平分页与小组件页的纵向分页共用同一个实例。
//  手指移动超过 lockDistance 后，按「主轴是否明显占优」一次性锁定方向，
//  之后两个分页器都只认这个方向，避免纵滑时外层把横向抖动当成翻页。
//

import Foundation
import CoreGraphics

final class AxisArbiter {
    enum Axis {
        case undecided
        case horizontal
        case vertical
    }

    private(set) var axis: Axis = .undecided

    /// 横向要移动得更远、更「正」才锁定：纵滑时手指的横向抖动通常只有几 pt，
    /// 12pt 的门槛能把它挡在翻页之前；纵向 6pt 就锁，保证小组件页跟手。
    private let horizontalLock: CGFloat = 12
    private let verticalLock: CGFloat = 6
    /// 横向要求明显占优，纵向只要不比横向更偏就锁纵向
    private let horizontalDominance: CGFloat = 1.45
    private let verticalDominance: CGFloat = 1.00
    /// 手势事件中断（比如手指抬起的回调没到）时自动复位
    private let idleReset: TimeInterval = 0.6

    private var lastUpdate = Date.distantPast

    /// 供分页器扣掉锁定门槛，避免页面在锁定瞬间跳一段
    var horizontalEngage: CGFloat { horizontalLock }
    var verticalEngage: CGFloat { verticalLock }

    func begin() {
        axis = .undecided
        lastUpdate = Date()
    }

    func axis(for translation: CGSize) -> Axis {
        let now = Date()
        if now.timeIntervalSince(lastUpdate) > idleReset {
            axis = .undecided
        }
        lastUpdate = now

        guard axis == .undecided else { return axis }

        let dx = abs(translation.width)
        let dy = abs(translation.height)

        // 先判横向：门槛更高、要求横向明显占优；不满足时再看纵向。
        // 这样纵滑刚起步的几 pt 横向抖动不会被当成翻页。
        if dx >= horizontalLock, dx >= dy * horizontalDominance {
            axis = .horizontal
        } else if dy >= verticalLock, dy >= dx * verticalDominance {
            axis = .vertical
        } else if max(dx, dy) >= 24 {
            // 斜滑兜底：方向一直不明确但已经移动够远时，按较大边锁定。
            // 纵滑在 6pt 就已经锁成 vertical，走不到这里；只有接近 45° 的斜滑会用到。
            axis = dx >= dy ? .horizontal : .vertical
        }
        return axis
    }

    func reset() {
        axis = .undecided
        lastUpdate = Date()
    }
}
