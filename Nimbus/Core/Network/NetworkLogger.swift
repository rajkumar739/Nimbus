//
//  NetworkLogger.swift
//  Nimbus
//
//  Created by Canticle Technologies on 09/12/26.
//

import Foundation

/// Debug console logger for formatted API requests, responses, and decoding errors.
public enum NetworkLogger {

    /// Toggle console logging in DEBUG builds.
    public static var isEnabled: Bool = true

    private static let separator = "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

    // MARK: - Public Logging Methods

    /// Prints outgoing HTTP request details (method, URL, headers, and pretty-printed JSON body).
    public static func logRequest(_ request: URLRequest) {
        #if DEBUG
        guard isEnabled else { return }

        let method = request.httpMethod ?? "UNKNOWN"
        let urlString = request.url?.absoluteString ?? "N/A"
        let timestamp = formattedTimestamp()

        var lines: [String] = [
            "",
            separator,
            "🚀 [API REQUEST] [\(timestamp)]",
            "➡️ \(method) \(urlString)"
        ]

        if let headers = request.allHTTPHeaderFields, !headers.isEmpty {
            lines.append("📋 Headers:")
            for key in headers.keys.sorted() {
                if let value = headers[key] {
                    lines.append("   \(key): \(value)")
                }
            }
        }

        if let body = request.httpBody, !body.isEmpty {
            lines.append("📦 Body:")
            if let contentType = request.value(forHTTPHeaderField: APIConstants.Headers.contentType),
               contentType.lowercased().contains("multipart/form-data") {
                lines.append("<Multipart Form Data: \(body.count) bytes>")
            } else {
                lines.append(prettyPrintedString(from: body))
            }
        } else {
            lines.append("📦 Body: <Empty>")
        }

        lines.append(separator)
        print(lines.joined(separator: "\n"))
        #endif
    }

    /// Prints incoming HTTP response details (status code, duration, headers, and pretty-printed body or error).
    public static func logResponse(
        request: URLRequest,
        response: URLResponse?,
        data: Data?,
        error: Error?,
        duration: TimeInterval
    ) {
        #if DEBUG
        guard isEnabled else { return }

        let method = request.httpMethod ?? "UNKNOWN"
        let urlString = request.url?.absoluteString ?? "N/A"
        let timestamp = formattedTimestamp()
        let durationMs = String(format: "%.0f ms", duration * 1000)

        let httpResponse = response as? HTTPURLResponse
        let statusCode = httpResponse?.statusCode
        let statusIcon: String
        if let code = statusCode {
            statusIcon = (200...299).contains(code) ? "✅" : "⚠️"
        } else {
            statusIcon = "❌"
        }

        var lines: [String] = [
            "",
            separator,
            "\(statusIcon) [API RESPONSE] [\(timestamp)] (\(durationMs))",
            "⬅️ \(method) \(urlString)"
        ]

        if let statusCode = statusCode {
            let localizedStatus = HTTPURLResponse.localizedString(forStatusCode: statusCode)
            lines.append("📊 Status: \(statusCode) (\(localizedStatus))")
        }

        if let error = error {
            lines.append("❌ Error: \(error.localizedDescription)")
        }

        if let data = data, !data.isEmpty {
            lines.append("📥 Response Body:")
            lines.append(prettyPrintedString(from: data))
        } else {
            lines.append("📥 Response Body: <Empty>")
        }

        lines.append(separator)
        print(lines.joined(separator: "\n"))
        #endif
    }

    /// Prints detailed decoding error information when response JSON does not match the expected model.
    public static func logDecodingError(
        _ error: Error,
        for request: URLRequest,
        data: Data?
    ) {
        #if DEBUG
        guard isEnabled else { return }

        let urlString = request.url?.absoluteString ?? "N/A"
        var lines: [String] = [
            "",
            separator,
            "❌ [API DECODING ERROR] \(urlString)",
            "🔍 Details: \(error)"
        ]

        if let data = data, !data.isEmpty {
            lines.append("📥 Raw Payload:")
            lines.append(prettyPrintedString(from: data))
        }

        lines.append(separator)
        print(lines.joined(separator: "\n"))
        #endif
    }

    // MARK: - Formatting Helpers

    private static func prettyPrintedString(from data: Data) -> String {
        if let jsonObject = try? JSONSerialization.jsonObject(with: data, options: []),
           let prettyData = try? JSONSerialization.data(withJSONObject: jsonObject, options: [.prettyPrinted, .sortedKeys]),
           let prettyString = String(data: prettyData, encoding: .utf8) {
            return prettyString
        }
        return String(data: data, encoding: .utf8) ?? "<Binary Data: \(data.count) bytes>"
    }

    private static func formattedTimestamp() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter.string(from: Date())
    }
}
