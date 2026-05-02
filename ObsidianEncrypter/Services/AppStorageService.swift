import Foundation
import Combine

struct AppStorageService {
    let gitRepoPathUpdated: () -> AnyPublisher<URL?, Never>
    let vaultRepoPathUpdated: () -> AnyPublisher<URL?, Never>
    let decryptInputRepoPathUpdated: () -> AnyPublisher<URL?, Never>
    let decryptOutputRepoPathUpdated: () -> AnyPublisher<URL?, Never>

    let saveGitRepoPath: (URL) -> Void
    let saveVaultRepoPath: (URL) -> Void
    let saveDecryptInputRepoPath: (URL) -> Void
    let saveDecryptOutputRepoPath: (URL) -> Void
}

extension AppStorageService {
    static func make(defaults: UserDefaults = .standard) -> AppStorageService {
        let gitKey = "git_repo_path"
        let vaultKey = "vault_repo_path"
        let decryptInputKey = "decrypt_input_repo_path"
        let decryptOutputKey = "decrypt_output_repo_path"

        func subject(for key: String) -> CurrentValueSubject<URL?, Never> {
            let initial = defaults.string(forKey: key).map { URL(filePath: $0) }
            return CurrentValueSubject(initial)
        }

        let gitSubject = subject(for: gitKey)
        let vaultSubject = subject(for: vaultKey)
        let decryptInputSubject = subject(for: decryptInputKey)
        let decryptOutputSubject = subject(for: decryptOutputKey)

        func save(_ url: URL, _ key: String, _ subject: CurrentValueSubject<URL?, Never>) {
            defaults.set(url.path(percentEncoded: false), forKey: key)
            subject.send(url)
        }

        return AppStorageService(
            gitRepoPathUpdated: { gitSubject.eraseToAnyPublisher() },
            vaultRepoPathUpdated: { vaultSubject.eraseToAnyPublisher() },
            decryptInputRepoPathUpdated: { decryptInputSubject.eraseToAnyPublisher() },
            decryptOutputRepoPathUpdated: { decryptOutputSubject.eraseToAnyPublisher() },
            saveGitRepoPath: { save($0, gitKey, gitSubject) },
            saveVaultRepoPath: { save($0, vaultKey, vaultSubject) },
            saveDecryptInputRepoPath: { save($0, decryptInputKey, decryptInputSubject) },
            saveDecryptOutputRepoPath: { save($0, decryptOutputKey, decryptOutputSubject) }
        )
    }
}
