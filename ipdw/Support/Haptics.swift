//
//  Haptics.swift
//  ipdw
//
//  触感反馈。翻页、切排列、点按钮各用不同力度，让滑动有「到位」的感觉。
//

import UIKit

enum Haptics {
    static func soft() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }

    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
}
