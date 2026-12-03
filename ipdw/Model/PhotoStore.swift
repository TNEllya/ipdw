//
//  PhotoStore.swift
//  ipdw
//
//  照片页与图片小组件的本地存储。用 PhotosPicker 选图（不需要相册权限），
//  原始数据写到 Application Support，只把文件名存进 Config。
//

import Foundation
import UIKit

enum PhotoStore {
    private static let directoryName = "ipdw-photos"

    static var directory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory,
                                            in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let url = base.appendingPathComponent(directoryName, isDirectory: true)
        if !FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        return url
    }

    /// 保存一张图，返回新的文件名；旧图会被清掉，只保留最新一张。
    static func save(_ data: Data) -> String? {
        let name = "photo-\(Int(Date().timeIntervalSince1970)).jpg"
        let url = directory.appendingPathComponent(name)
        do {
            try data.write(to: url, options: .atomic)
        } catch {
            return nil
        }
        prune(keeping: name)
        return name
    }

    static func url(for name: String) -> URL {
        directory.appendingPathComponent(name)
    }

    static func load(_ name: String?) -> UIImage? {
        guard let name, !name.isEmpty else { return nil }
        return UIImage(contentsOfFile: url(for: name).path)
    }

    static func remove(_ name: String?) {
        guard let name, !name.isEmpty else { return }
        try? FileManager.default.removeItem(at: url(for: name))
    }

    private static func prune(keeping name: String) {
        let contents = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        for file in contents where file != name {
            try? FileManager.default.removeItem(at: directory.appendingPathComponent(file))
        }
    }
}
