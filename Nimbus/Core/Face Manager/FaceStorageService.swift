//
//  FaceStorageService.swift
//  Nimbus
//
//  Thread-safe persistence layer for registered face biometric embeddings.
//

import Foundation

public protocol FaceStorageProtocol {
    func saveFace(_ face: RegisteredFace) throws
    func getFace(for userId: String) -> RegisteredFace?
    func getAllFaces() -> [RegisteredFace]
    func deleteFace(for userId: String) -> Bool
    func clearAll()
}

public final class FaceStorageService: FaceStorageProtocol {
    
    // MARK: - Properties
    
    private let userDefaults: UserDefaults
    private let storageKey = "com.nimbus.face.registeredFaces"
    private let queue = DispatchQueue(label: "com.nimbus.face.storage.queue", attributes: .concurrent)
    
    // MARK: - Initializer
    
    public init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }
    
    // MARK: - FaceStorageProtocol
    
    public func saveFace(_ face: RegisteredFace) throws {
        try queue.sync(flags: .barrier) {
            var faces = loadAllFacesInternal()
            faces.removeAll { $0.userId == face.userId }
            faces.append(face)
            
            let data = try JSONEncoder().encode(faces)
            userDefaults.set(data, forKey: storageKey)
        }
    }
    
    public func getFace(for userId: String) -> RegisteredFace? {
        queue.sync {
            let faces = loadAllFacesInternal()
            return faces.first { $0.userId == userId }
        }
    }
    
    public func getAllFaces() -> [RegisteredFace] {
        queue.sync {
            loadAllFacesInternal()
        }
    }
    
    public func deleteFace(for userId: String) -> Bool {
        queue.sync(flags: .barrier) {
            var faces = loadAllFacesInternal()
            let initialCount = faces.count
            faces.removeAll { $0.userId == userId }
            if faces.count != initialCount {
                if let data = try? JSONEncoder().encode(faces) {
                    userDefaults.set(data, forKey: storageKey)
                    return true
                }
            }
            return false
        }
    }
    
    public func clearAll() {
        queue.sync(flags: .barrier) {
            userDefaults.removeObject(forKey: storageKey)
        }
    }
    
    // MARK: - Private Helpers
    
    private func loadAllFacesInternal() -> [RegisteredFace] {
        guard let data = userDefaults.data(forKey: storageKey) else { return [] }
        return (try? JSONDecoder().decode([RegisteredFace].self, from: data)) ?? []
    }
}
