//
//  MultipartFormData.swift
//  Nimbus
//
//  Created by Canticle Technologies on 29/12/26.
//

import Foundation
import UniformTypeIdentifiers

/// Represents a binary file attachment for `multipart/form-data` uploads.
public struct MultipartFormFile: Equatable {
    public let data: Data
    public let fileName: String
    public let mimeType: String

    public init(data: Data, fileName: String, mimeType: String) {
        self.data = data
        self.fileName = fileName
        self.mimeType = mimeType
    }

    /// Reads file bytes from a local URL (including security-scoped URLs) and infers its MIME type.
    public static func load(from url: URL) throws -> MultipartFormFile {
        let data = try FileBase64Helper.fileData(from: url)
        let rawName = url.lastPathComponent.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedName = rawName.isEmpty ? "attachment" : rawName
        return MultipartFormFile(
            data: data,
            fileName: resolvedName,
            mimeType: mimeType(for: url)
        )
    }

    /// Reads file bytes asynchronously and delivers the `MultipartFormFile` on the main queue.
    public static func loadAsync(
        from url: URL,
        completion: @escaping (Result<MultipartFormFile, Error>) -> Void
    ) {
        DispatchQueue.global(qos: .userInitiated).async {
            let result: Result<MultipartFormFile, Error>
            do {
                result = .success(try load(from: url))
            } catch {
                result = .failure(error)
            }
            DispatchQueue.main.async {
                completion(result)
            }
        }
    }

    /// Resolves an HTTP MIME type from the URL's file extension.
    public static func mimeType(for url: URL) -> String {
        let ext = url.pathExtension.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if #available(iOS 14.0, *), !ext.isEmpty,
           let utType = UTType(filenameExtension: ext),
           let preferredMime = utType.preferredMIMEType {
            return preferredMime
        }
        switch ext {
        case "pdf":
            return "application/pdf"
        case "jpg", "jpeg":
            return "image/jpeg"
        case "png":
            return "image/png"
        case "gif":
            return "image/gif"
        case "heic":
            return "image/heic"
        default:
            return "application/octet-stream"
        }
    }
}

/// Builds an RFC 7578 `multipart/form-data` HTTP request body from text and file parts.
public struct MultipartFormData: Equatable {
    private static let lineBreak = "\r\n"

    public let boundary: String
    private var body = Data()

    public init(boundary: String = "Boundary-\(UUID().uuidString)") {
        self.boundary = boundary
    }

    /// Value to pass for the HTTP `Content-Type` header.
    public var contentTypeHeader: String {
        return APIConstants.Headers.multipartFormData(boundary: boundary)
    }

    /// Appends a UTF-8 text form field.
    public mutating func appendTextField(name: String, value: String) {
        appendString("--\(boundary)\(Self.lineBreak)")
        appendString("Content-Disposition: form-data; name=\"\(sanitizedHeaderValue(name))\"\(Self.lineBreak)")
        appendString(Self.lineBreak)
        appendString(value)
        appendString(Self.lineBreak)
    }

    /// Appends a binary file form part.
    public mutating func appendFileField(
        name: String,
        fileName: String,
        mimeType: String,
        data: Data
    ) {
        appendString("--\(boundary)\(Self.lineBreak)")
        appendString("Content-Disposition: form-data; name=\"\(sanitizedHeaderValue(name))\"; filename=\"\(sanitizedHeaderValue(fileName))\"\(Self.lineBreak)")
        appendString("Content-Type: \(sanitizedHeaderValue(mimeType))\(Self.lineBreak)")
        appendString(Self.lineBreak)
        body.append(data)
        appendString(Self.lineBreak)
    }

    /// Finalizes and returns the encoded multipart HTTP body including the closing boundary.
    public func encoded() -> Data {
        var finalized = body
        if let closing = "--\(boundary)--\(Self.lineBreak)".data(using: .utf8) {
            finalized.append(closing)
        }
        return finalized
    }

    private mutating func appendString(_ string: String) {
        if let data = string.data(using: .utf8) {
            body.append(data)
        }
    }

    private func sanitizedHeaderValue(_ value: String) -> String {
        return value
            .replacingOccurrences(of: "\r", with: "")
            .replacingOccurrences(of: "\n", with: "")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }
}
