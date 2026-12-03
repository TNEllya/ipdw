//
//  PhotoPage.swift
//  ipdw
//
//  照片页：一张铺满的图 + 角落时间。用 PhotosPicker 选图（系统选择器，不需要相册权限）。
//

import SwiftUI
import PhotosUI
import UIKit

struct PhotoPage: View {
    let config: Config

    @EnvironmentObject private var settings: SettingsStore
    @Environment(\.colorScheme) private var scheme

    @State private var pickerItem: PhotosPickerItem?

    var body: some View {
        TimelineView(.periodic(from: Date(), by: 1)) { context in
            GeometryReader { geo in
                ZStack(alignment: .bottomLeading) {
                    background(width: geo.size.width, height: geo.size.height)

                    timeOverlay(now: context.date)
                        .padding(.horizontal, max(28, geo.size.width * 0.05))
                        .padding(.bottom, max(22, geo.size.height * 0.08))
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .clipped()
            }
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                guard let data = try? await item.loadTransferable(type: Data.self),
                      let name = PhotoStore.save(data) else { return }
                await MainActor.run {
                    settings.config.photoName = name
                    pickerItem = nil
                    Haptics.soft()
                }
            }
        }
    }

    @ViewBuilder
    private func background(width: CGFloat, height: CGFloat) -> some View {
        if let image = PhotoStore.load(config.photoName) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: width, height: height)
                .clipped()
        } else {
            VStack(spacing: 14) {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 34, weight: .ultraLight))
                Text("选一张照片，横屏会更像待机画面")
                    .font(.system(size: 13, weight: .medium))

                PhotosPicker(selection: $pickerItem, matching: .images) {
                    Text("选择照片")
                        .font(.system(size: 13, weight: .semibold))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 9)
                        .background(Palette.chromeFill(scheme), in: Capsule())
                        .overlay(Capsule().strokeBorder(Palette.hairline(scheme), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            .foregroundStyle(Palette.primary(scheme).opacity(0.55))
            .frame(width: width, height: height)
            .background(Palette.background(scheme))
        }
    }

    private func timeOverlay(now: Date) -> some View {
        let snapshot = ClockFormat.snapshot(now, config: config)

        return VStack(alignment: .leading, spacing: 2) {
            Text(snapshot.clockText)
                .font(.system(size: 46, weight: .thin))
                .monospacedDigit()
                .contentTransition(.numericText())

            if config.showDate {
                Text("\(snapshot.weekdayText) · \(snapshot.dateText)")
                    .font(.system(size: 12, weight: .medium))
                    .opacity(0.65)
            }
        }
        .foregroundStyle(Color.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            Color.black.opacity(0.28),
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
    }
}

#Preview {
    PhotoPage(config: Config())
        .environmentObject(SettingsStore())
        .preferredColorScheme(.dark)
}
