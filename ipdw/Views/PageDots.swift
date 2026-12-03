//
//  PageDots.swift
//  ipdw
//
//  底部页码点：当前页拉长成胶囊，切页时弹簧过渡。
//

import SwiftUI

struct PageDots: View {
    let count: Int
    let index: Int

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(Palette.primary(scheme).opacity(i == index ? 0.62 : 0.20))
                    .frame(width: i == index ? 16 : 5, height: 5)
            }
        }
        .animation(.spring(response: 0.36, dampingFraction: 0.82), value: index)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        PageDots(count: 4, index: 1)
    }
    .preferredColorScheme(.dark)
}
