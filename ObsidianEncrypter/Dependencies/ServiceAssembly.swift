//
//  ServiceAssembly.swift
//  ObsidianEncrypter
//
//  Created by Sedinkin on 06.03.2024.
//

final class ServiceAssembly: Assembly {
    var fileManager: FileManagerService {
        define(.signleton, object: .defaultFileManager())
    }

    var appStorageService: AppStorageService {
        define(.signleton, object: .make())
    }

    var cryptoEngine: CryptoEngine {
        define(.signleton, object: .make())
    }

    var encryptService: EncryptService {
        define(
            .signleton,
            object: .defaultService(
                fileManager: fileManager,
                shellExecutor: shellExecutor,
                cryptoEngine: cryptoEngine
            )
        )
    }

    var shellExecutor: ShellExecutor {
        define(.signleton, object: .baseExecutor())
    }

    var checkpassService: CheckpassService {
        define(
            .signleton,
            object: .defaultService(
                fileManager: fileManager,
                cryptoEngine: cryptoEngine
            )
        )
    }

    var keychainService: KeychainPasswordService {
        define(.signleton, object: .defaultService(.codableService()))
    }
}
