//
//  CheckpassService.swift
//  ObsidianEncrypter
//
//  Created by Sedinkin on 15.02.2024.
//

import Foundation

struct CheckpassService {
    let checkPassfile: (CheckpassPayload) async throws -> CheckStatus
    let createPassfile: (CreatePassfilePayload) async throws -> Void
}

extension CheckpassService {
    enum CheckStatus {
        case fileNotExist
        case matched
        case notMatch
    }

    enum Constants {
        static let checkpassSuffix = ".checkpass"
    }

    struct CheckpassPayload {
        let repo: URL
        let pass: String
    }

    struct CreatePassfilePayload {
        let repo: URL
        let name: String
        let pass: String
    }
}

extension CheckpassService {
    static func defaultService(
        fileManager: FileManagerService,
        cryptoEngine: CryptoEngine
    ) -> CheckpassService {
        let service = CheckpassServiceImp(
            fileManager: fileManager,
            cryptoEngine: cryptoEngine
        )
        return Self(
            checkPassfile: service.checkPassfile(payload:),
            createPassfile: service.createPassfile(payload:)
        )
    }
}

// MARK: - Implementation

private final class CheckpassServiceImp {
    private let fileManager: FileManagerService
    private let cryptoEngine: CryptoEngine

    init(fileManager: FileManagerService, cryptoEngine: CryptoEngine) {
        self.fileManager = fileManager
        self.cryptoEngine = cryptoEngine
    }

    func checkPassfile(
        payload: CheckpassService.CheckpassPayload
    ) async throws -> CheckpassService.CheckStatus {
        let fileManager = self.fileManager
        let cryptoEngine = self.cryptoEngine

        let task = Task.detached(priority: .userInitiated) { () -> CheckpassService.CheckStatus in
            let contents = try fileManager.contentsOfDirectory(payload.repo.path(percentEncoded: false))
            let existing = contents.first { $0.hasSuffix(CheckpassService.Constants.checkpassSuffix) }
            guard let existing else {
                return .fileNotExist
            }

            let fileURL = payload.repo.appendingPathComponent(existing)
            let fileData: Data
            do {
                fileData = try Data(contentsOf: fileURL)
            } catch {
                throw CryptoEngineError.ioFailure
            }

            do {
                let isValid = try cryptoEngine.verifyCheckpass(fileData, payload.pass)
                return isValid ? .matched : .notMatch
            } catch CryptoEngineError.invalidCheckpassFile {
                return .notMatch
            }
        }

        return try await task.value
    }

    func createPassfile(
        payload: CheckpassService.CreatePassfilePayload
    ) async throws {
        let fileManager = self.fileManager
        let cryptoEngine = self.cryptoEngine

        let task = Task.detached(priority: .userInitiated) { () throws -> Void in
            let contents = try fileManager.contentsOfDirectory(payload.repo.path(percentEncoded: false))
            if let existing = contents.first(where: { $0.hasSuffix(CheckpassService.Constants.checkpassSuffix) }) {
                let deletePath = payload.repo.appendingPathComponent(existing)
                try fileManager.removeItem(deletePath)
            }

            let fileName = payload.name + CheckpassService.Constants.checkpassSuffix
            let fileURL = payload.repo.appendingPathComponent(fileName)
            let blob = try cryptoEngine.createCheckpass(payload.pass)
            try blob.write(to: fileURL, options: .atomic)
        }

        try await task.value
    }
}
