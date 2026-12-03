//
//  StandByBackground.swift
//  ipdw
//
//  纯平面背景：深色为纯黑（OLED 省电），浅色为近白。
//  不使用任何渐变或光晕。
//

import SwiftUI

struct StandByBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Palette.background(scheme)
            .ignoresSafeArea()
    }
}

#Preview {
    StandByBackground()
}
