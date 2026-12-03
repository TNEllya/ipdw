//
//  BannerOverlay.swift
//  ipdw
//
//  顶部通知 / 信息横幅：下坠入场、4.5 秒自动收起、上滑或点击关掉。
//

import SwiftUI

struct BannerOverlay: View {
    @EnvironmentObject private var banners: BannerCenter
    @Environment(\.colorScheme) private var scheme

    private var spring: Animation {
        .spring(response: 0.46, dampingFraction: 0.82, blendDuration: 0.2)
    }

    var body: some View {
        VStack(spacing: 8) {
            ForEach(banners.items) { item in
                BannerRow(item: item) {
                    withAnimation(spring) {
                        banners.dismiss(item.id)
                    }
                }
                .transition(.asymmetric(
                    insertion: .move(edge: .top).combined(with: .opacity),
                    removal: .opacity.combined(with: .scale(scale: 0.96, anchor: .top))
                ))
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, max(30, 24))
        .padding(.top, 12)
        .animation(spring, value: banners.items)
        .allowsHitTesting(!banners.items.isEmpty)
    }
}

private struct BannerRow: View {
    let item: BannerItem
    let onDismiss: () -> Void

    @Environment(\.colorScheme) private var scheme
    @State private var dragUp: CGFloat = 0

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Palette.primary(scheme).opacity(0.10))
                .frame(width: 28, height: 28)
                .overlay(
                    Image(systemName: item.source == "信息" ? "message.fill" : "bell.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Palette.primary(scheme).opacity(0.65))
                )

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(item.source)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Palette.primary(scheme).opacity(0.45))
                    Spacer(minLength: 0)
                    Text("现在")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Palette.primary(scheme).opacity(0.28))
                }

                Text(item.title)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)

                Text(item.body)
                    .font(.system(size: 12, weight: .regular))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .opacity(0.8)
            }
        }
        .foregroundStyle(Palette.primary(scheme))
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(maxWidth: 460, alignment: .leading)
        .background(
            Palette.chromeFill(scheme).opacity(scheme == .light ? 0.98 : 0.96),
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Palette.hairline(scheme), lineWidth: 1)
        )
        .offset(y: dragUp)
        .opacity(dragUp < -6 ? 0.4 : 1)
        .gesture(
            DragGesture(minimumDistance: 8)
                .onChanged { value in
                    dragUp = min(0, value.translation.height)
                }
                .onEnded { value in
                    if value.translation.height < -22 {
                        onDismiss()
                    } else {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) {
                            dragUp = 0
                        }
                    }
                }
        )
        .onTapGesture(perform: onDismiss)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        BannerOverlay()
            .environmentObject(BannerCenter.shared)
    }
    .preferredColorScheme(.dark)
}
