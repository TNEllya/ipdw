//
//  CityCatalog.swift
//  ipdw
//
//  世界时钟可选城市。key 直接用 IANA 时区标识，省掉一张时区映射表。
//

import Foundation

struct City: Identifiable, Hashable {
    let id: String
    let title: String
}

enum CityCatalog {
    static let all: [City] = [
        City(id: "Asia/Shanghai",        title: "上海"),
        City(id: "Asia/Hong_Kong",       title: "香港"),
        City(id: "Asia/Taipei",          title: "台北"),
        City(id: "Asia/Tokyo",           title: "东京"),
        City(id: "Asia/Seoul",           title: "首尔"),
        City(id: "Asia/Singapore",       title: "新加坡"),
        City(id: "Asia/Dubai",           title: "迪拜"),
        City(id: "Asia/Kolkata",         title: "孟买"),
        City(id: "Europe/London",        title: "伦敦"),
        City(id: "Europe/Paris",         title: "巴黎"),
        City(id: "Europe/Berlin",        title: "柏林"),
        City(id: "Europe/Moscow",        title: "莫斯科"),
        City(id: "America/New_York",     title: "纽约"),
        City(id: "America/Chicago",      title: "芝加哥"),
        City(id: "America/Los_Angeles",  title: "洛杉矶"),
        City(id: "America/Sao_Paulo",    title: "圣保罗"),
        City(id: "Australia/Sydney",     title: "悉尼"),
        City(id: "Pacific/Honolulu",     title: "檀香山")
    ]

    static func title(for identifier: String) -> String {
        if let city = all.first(where: { $0.id == identifier }) {
            return city.title
        }
        if let last = identifier.split(separator: "/").last {
            return String(last).replacingOccurrences(of: "_", with: " ")
        }
        return identifier
    }
}
