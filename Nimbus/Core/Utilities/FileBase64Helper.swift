//
//  FileBase64Helper.swift
//  Nimbus
//
//  Created by Canticle Technologies on 16/12/26.
//

import Foundation

/// Errors thrown while reading a local file for Base64 conversion.
public enum FileBase64Error: LocalizedError, Equatable {
    case unreadableFile
    case emptyFile

    public var errorDescription: String? {
        switch self {
        case .unreadableFile:
            return "Unable to read the selected file. Please choose another file."
        case .emptyFile:
            return "The selected file is empty."
        }
    }
}

/// Common utility for converting local file URLs or raw `Data` into Base64-encoded strings.
public enum FileBase64Helper {

    /// Reads raw `Data` from `url` (handling security-scoped access when needed) and validates it is non-empty.
    public static func fileData(from url: URL) throws -> Data {
        let didStartAccessing = url.startAccessingSecurityScopedResource()
        defer {
            if didStartAccessing {
                url.stopAccessingSecurityScopedResource()
            }
        }

        let data: Data
        do {
            data = try Data(contentsOf: url, options: .mappedIfSafe)
        } catch {
            throw FileBase64Error.unreadableFile
        }

        guard !data.isEmpty else {
            throw FileBase64Error.emptyFile
        }

        return data
    }

    /// Reads the file at `url` (handling security-scoped access when needed) and returns its Base64 string.
    public static func base64String(from url: URL) throws -> String {
        let data = try fileData(from: url)
        return base64String(from: data)
    }

    /// Reads the file at `url` asynchronously and returns the Base64 string on the main queue.
    public static func base64StringAsync(
        from url: URL,
        completion: @escaping (Result<String, Error>) -> Void
    ) {
        DispatchQueue.global(qos: .userInitiated).async {
            let result: Result<String, Error>
            do {
                result = .success(try base64String(from: url))
            } catch {
                result = .failure(error)
            }
            DispatchQueue.main.async {
                completion(result)
            }
        }
    }

    /// Encodes raw `Data` into a Base64-encoded string.
    public static func base64String(from data: Data) -> String {
        return data.base64EncodedString()
    }
}
