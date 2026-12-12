//
//  WeatherService.swift
//  ipdw
//
//  天气数据来自 Open-Meteo：免费、无需 API Key、HTTPS，适合免费账号侧载的 App。
//  城市搜索走它的 geocoding 接口，实况与当日高低温走 forecast 接口。
//
//  设计：
//  - 结果缓存到 UserDefaults，离线或接口抽风时继续显示上一次的数据。
//  - 前台每 15 分钟刷新一次（由 StandByRootView 的 task 驱动），设置页可手动刷新。
//  - 卡片只在经纬度与当前设置匹配时才显示快照，避免换了城市还挂着旧城市的温度。
//

import Foundation
import Combine

struct WeatherPlace: Identifiable, Equatable {
    let name: String
    let subtitle: String
    let latitude: Double
    let longitude: Double

    var id: String { "\(name)|\(latitude)|\(longitude)" }
}

struct WeatherCondition {
    let text: String
    let symbol: String

    init(code: Int, isDay: Bool) {
        switch code {
        case 0:
            text = "晴"
            symbol = isDay ? "sun.max.fill" : "moon.stars.fill"
        case 1:
            text = "大部晴朗"
            symbol = isDay ? "sun.max.fill" : "moon.fill"
        case 2:
            text = "多云"
            symbol = isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3:
            text = "阴"
            symbol = "cloud.fill"
        case 45:
            text = "雾"
            symbol = "cloud.fog.fill"
        case 48:
            text = "雾凇"
            symbol = "cloud.fog.fill"
        case 51:
            text = "小毛毛雨"
            symbol = "cloud.drizzle.fill"
        case 53:
            text = "毛毛雨"
            symbol = "cloud.drizzle.fill"
        case 55:
            text = "大毛毛雨"
            symbol = "cloud.drizzle.fill"
        case 56, 57:
            text = "冻毛毛雨"
            symbol = "cloud.sleet.fill"
        case 61:
            text = "小雨"
            symbol = "cloud.rain.fill"
        case 63:
            text = "中雨"
            symbol = "cloud.rain.fill"
        case 65:
            text = "大雨"
            symbol = "cloud.heavyrain.fill"
        case 66, 67:
            text = "冻雨"
            symbol = "cloud.sleet.fill"
        case 71:
            text = "小雪"
            symbol = "cloud.snow.fill"
        case 73:
            text = "中雪"
            symbol = "cloud.snow.fill"
        case 75:
            text = "大雪"
            symbol = "cloud.snow.fill"
        case 77:
            text = "米雪"
            symbol = "cloud.snow.fill"
        case 80:
            text = "小阵雨"
            symbol = isDay ? "cloud.sun.rain.fill" : "cloud.moon.rain.fill"
        case 81:
            text = "阵雨"
            symbol = "cloud.rain.fill"
        case 82:
            text = "强阵雨"
            symbol = "cloud.heavyrain.fill"
        case 85:
            text = "小阵雪"
            symbol = "cloud.snow.fill"
        case 86:
            text = "强阵雪"
            symbol = "cloud.snow.fill"
        case 95:
            text = "雷阵雨"
            symbol = "cloud.bolt.rain.fill"
        case 96:
            text = "雷阵雨伴冰雹"
            symbol = "cloud.bolt.rain.fill"
        case 99:
            text = "强雷暴伴冰雹"
            symbol = "cloud.bolt.rain.fill"
        default:
            text = "未知"
            symbol = "cloud.fill"
        }
    }
}

struct WeatherSnapshot: Codable, Equatable {
    var place: String
    let latitude: Double
    let longitude: Double
    let temperature: Double
    let code: Int
    let isDay: Bool
    let high: Double
    let low: Double
    let updated: Date

    var condition: WeatherCondition { WeatherCondition(code: code, isDay: isDay) }
    var temperatureText: String { "\(Int(temperature.rounded()))°" }
    var highLowText: String { "最高 \(Int(high.rounded()))° · 最低 \(Int(low.rounded()))°" }
}

final class WeatherService: ObservableObject {
    static let shared = WeatherService()

    @Published private(set) var snapshot: WeatherSnapshot?
    @Published private(set) var isLoading = false
    @Published private(set) var errorText: String?
    @Published private(set) var places: [WeatherPlace] = []
    @Published private(set) var isSearching = false
    @Published private(set) var searchError: String?

    private let cacheKey = "ipdw.weather.snapshot.v1"
    private var loadedKey = ""
    /// 换城市 / 手动刷新时可能有多个请求在飞，只让最后一次写入结果
    private var requestToken = 0

    private init() {
        if let data = UserDefaults.standard.data(forKey: cacheKey),
           let cached = try? JSONDecoder().decode(WeatherSnapshot.self, from: data) {
            snapshot = cached
            loadedKey = Self.key(place: cached.place, latitude: cached.latitude, longitude: cached.longitude)
        }
    }

    private static func key(place: String, latitude: Double, longitude: Double) -> String {
        "\(place)|\(latitude)|\(longitude)"
    }

    /// 只保留与当前设置同城市的快照，避免换了城市还显示旧城市温度。
    func currentSnapshot(latitude: Double, longitude: Double) -> WeatherSnapshot? {
        guard let snapshot else { return nil }
        guard abs(snapshot.latitude - latitude) < 0.05,
              abs(snapshot.longitude - longitude) < 0.05 else { return nil }
        return snapshot
    }

    @MainActor
    func refresh(place: String, latitude: Double, longitude: Double, force: Bool = false) async {
        let key = Self.key(place: place, latitude: latitude, longitude: longitude)

        if !force, key == loadedKey, let snapshot,
           Date().timeIntervalSince(snapshot.updated) < 15 * 60 {
            return
        }

        requestToken += 1
        let token = requestToken
        isLoading = true
        errorText = nil
        defer {
            if token == requestToken { isLoading = false }
        }

        do {
            var fresh = try await Self.fetch(latitude: latitude, longitude: longitude)
            guard token == requestToken else { return }
            fresh.place = place
            snapshot = fresh
            loadedKey = key
            if let data = try? JSONEncoder().encode(fresh) {
                UserDefaults.standard.set(data, forKey: cacheKey)
            }
        } catch {
            guard token == requestToken else { return }
            if let snapshot {
                let stamp = snapshot.updated.formatted(date: .omitted, time: .shortened)
                errorText = "更新失败 · 显示 \(stamp) 的数据"
            } else {
                errorText = "天气暂时取不到 · 检查网络"
            }
        }
    }

    @MainActor
    func search(_ query: String) async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            places = []
            searchError = "输入城市名"
            return
        }

        isSearching = true
        searchError = nil
        defer { isSearching = false }

        do {
            let found = try await Self.geocode(trimmed)
            places = found
            if found.isEmpty {
                searchError = "没找到「\(trimmed)」"
            }
        } catch {
            places = []
            searchError = "搜索失败 · 检查网络"
        }
    }

    // MARK: - Open-Meteo

    private struct ForecastResponse: Decodable {
        struct Current: Decodable {
            let temperature: Double
            let code: Int
            let isDay: Int

            enum CodingKeys: String, CodingKey {
                case temperature = "temperature_2m"
                case code = "weather_code"
                case isDay = "is_day"
            }
        }

        struct Daily: Decodable {
            let high: [Double]
            let low: [Double]

            enum CodingKeys: String, CodingKey {
                case high = "temperature_2m_max"
                case low = "temperature_2m_min"
            }
        }

        let current: Current
        let daily: Daily
    }

    private static func fetch(latitude: Double, longitude: Double) async throws -> WeatherSnapshot {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,weather_code,is_day"),
            URLQueryItem(name: "daily", value: "temperature_2m_max,temperature_2m_min"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "1")
        ]
        guard let url = components?.url else { throw URLError(.badURL) }

        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let decoded = try JSONDecoder().decode(ForecastResponse.self, from: data)
        guard let high = decoded.daily.high.first,
              let low = decoded.daily.low.first else {
            throw URLError(.cannotParseResponse)
        }

        return WeatherSnapshot(place: "",
                               latitude: latitude,
                               longitude: longitude,
                               temperature: decoded.current.temperature,
                               code: decoded.current.code,
                               isDay: decoded.current.isDay == 1,
                               high: high,
                               low: low,
                               updated: Date())
    }

    private struct GeocodeResponse: Decodable {
        struct Result: Decodable {
            let name: String
            let latitude: Double
            let longitude: Double
            let country: String?
            let admin1: String?
        }

        let results: [Result]?
    }

    private static func geocode(_ query: String) async throws -> [WeatherPlace] {
        var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")
        components?.queryItems = [
            URLQueryItem(name: "name", value: query),
            URLQueryItem(name: "count", value: "6"),
            URLQueryItem(name: "language", value: "zh"),
            URLQueryItem(name: "format", value: "json")
        ]
        guard let url = components?.url else { throw URLError(.badURL) }

        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let decoded = try JSONDecoder().decode(GeocodeResponse.self, from: data)
        return (decoded.results ?? []).map { result in
            let region = [result.admin1, result.country]
                .compactMap { $0 }
                .filter { !$0.isEmpty }
                .joined(separator: " · ")
            return WeatherPlace(name: result.name,
                                 subtitle: region,
                                 latitude: result.latitude,
                                 longitude: result.longitude)
        }
    }
}
