//
//  NewCheckpassFilePresenter.swift
//  ObsidianEncrypter
//
//  Created by Sedinkin on 14.02.2024.
//

import Foundation
import Combine

final class NewCheckpassFilePresenter {
    private let appStorageService: AppStorageService
    private let state: NewCheckpassState
    private let checkpassService: CheckpassService
    private let keychainService: KeychainPasswordService

    private var disposables = Set<AnyCancellable>()

    init(
        appStorageService: AppStorageService,
        state: NewCheckpassState,
        checkpassService: CheckpassService,
        keychainService: KeychainPasswordService
    ) {
        self.appStorageService = appStorageService
        self.state = state
        self.checkpassService = checkpassService
        self.keychainService = keychainService

        subscribePathChanges()
    }

    private func subscribePathChanges() {
        appStorageService
            .gitRepoPathUpdated()
            .compactMap { $0 }
            .sink { [state] in
                state.gitRepoPath = $0.path(percentEncoded: false)
            }
            .store(in: &disposables)
    }

    func createNewCheckpassFile() async {
        guard let gitRepoPath = state.gitRepoPath else {
            fatalError("Git path not set")
        }

        do {
            let gitPathUrl = URL(filePath: gitRepoPath)
            let createCheckpassPayload = CheckpassService.CreatePassfilePayload(
                repo: gitPathUrl,
                name: "checkpass",
                pass: state.checkfilePass
            )
            try await checkpassService.createPassfile(createCheckpassPayload)

            keychainService.savePassword(state.checkfilePass)

            await MainActor.run {
                state.checkfilePass = ""
                state.checkfilePassRepeat = ""
                state.needShowSavedAlert = true
            }
        } catch {
            fatalError(error.localizedDescription)
        }
    }

    func invalidateSaveState() {
        state.needShowSavedAlert = false
    }
}

final class NewCheckpassState: ObservableObject {
    @Published var gitRepoPath: String?
    @Published var checkfilePass: String = ""
    @Published var checkfilePassRepeat: String = ""
    @Published var needShowSavedAlert = false

    var isGitSet: Bool {
        !(gitRepoPath?.isEmpty ?? true)
    }

    var isReadyToCreate: Bool {
        !checkfilePass.isEmpty
            && checkfilePass == checkfilePassRepeat
            && isGitSet
    }
}
