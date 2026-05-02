import CryptoKit
import CommonCrypto
import Foundation

enum CryptoEngineError: Error {
    case unknownFormat
    case unsupportedVersion(UInt8)
    case authenticationFailure
    case kdfFailure
    case ioFailure
    case invalidCheckpassFile
}

struct CryptoEngine {
    static let magic: [UInt8] = Array("OEV1".utf8)
    static let currentVersion: UInt8 = 0x01
    static let saltLen = 16
    static let nonceLen = 12
    static let keyLen = 32
    static let macLen = 32
    static let checkpassFileLen = saltLen + macLen
    static let iterations: UInt32 = 600_000

    static let checkpassDomain = Data("ObsidianEncrypter checkpass v1".utf8)

    let encryptFile: (_ inputPath: URL, _ outputPath: URL, _ password: String) throws -> Void
    let decryptFile: (_ inputPath: URL, _ outputPath: URL, _ password: String) throws -> Void
    let createCheckpass: (_ password: String) throws -> Data
    let verifyCheckpass: (_ fileData: Data, _ password: String) throws -> Bool
}

extension CryptoEngine {
    static func make() -> CryptoEngine {
        CryptoEngine(
            encryptFile: { input, output, password in
                let plaintext = try Data(contentsOf: input)

                var salt = Data(count: saltLen)
                _ = salt.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, saltLen, $0.baseAddress!) }

                var nonceBytes = Data(count: nonceLen)
                _ = nonceBytes.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, nonceLen, $0.baseAddress!) }

                let key = try derivePBKDF2(password: password, salt: salt)
                let nonce = try AES.GCM.Nonce(data: nonceBytes)
                let sealed = try AES.GCM.seal(plaintext, using: SymmetricKey(data: key), nonce: nonce)

                var out = Data()
                out.append(contentsOf: magic)
                out.append(currentVersion)
                out.append(salt)
                out.append(nonceBytes)
                out.append(sealed.ciphertext)
                out.append(sealed.tag)
                try out.write(to: output, options: .atomic)
            },
            decryptFile: { input, output, password in
                let blob = try Data(contentsOf: input)
                let headerLen = magic.count + 1 + saltLen + nonceLen
                guard blob.count > headerLen + 16 else { throw CryptoEngineError.unknownFormat }

                guard Array(blob.prefix(magic.count)) == magic else {
                    throw CryptoEngineError.unknownFormat
                }
                let version = blob[magic.count]
                guard version == currentVersion else {
                    throw CryptoEngineError.unsupportedVersion(version)
                }

                var cursor = magic.count + 1
                let salt = blob.subdata(in: cursor..<(cursor + saltLen)); cursor += saltLen
                let nonceBytes = blob.subdata(in: cursor..<(cursor + nonceLen)); cursor += nonceLen
                let tagStart = blob.count - 16
                let ciphertext = blob.subdata(in: cursor..<tagStart)
                let tag = blob.subdata(in: tagStart..<blob.count)

                let key = try derivePBKDF2(password: password, salt: salt)
                let sealed = try AES.GCM.SealedBox(
                    nonce: AES.GCM.Nonce(data: nonceBytes),
                    ciphertext: ciphertext,
                    tag: tag
                )

                do {
                    let plaintext = try AES.GCM.open(sealed, using: SymmetricKey(data: key))
                    try plaintext.write(to: output, options: .atomic)
                } catch CryptoKitError.authenticationFailure {
                    throw CryptoEngineError.authenticationFailure
                }
            },
            createCheckpass: { password in
                var salt = Data(count: saltLen)
                _ = salt.withUnsafeMutableBytes {
                    SecRandomCopyBytes(kSecRandomDefault, saltLen, $0.baseAddress!)
                }
                let key = try derivePBKDF2(password: password, salt: salt)
                let mac = HMAC<SHA256>.authenticationCode(
                    for: checkpassDomain,
                    using: SymmetricKey(data: key)
                )
                return salt + Data(mac)
            },
            verifyCheckpass: { fileData, password in
                guard fileData.count == checkpassFileLen else {
                    throw CryptoEngineError.invalidCheckpassFile
                }
                let salt = Data(fileData.prefix(saltLen))
                let storedMac = Data(fileData.suffix(macLen))
                let key = try derivePBKDF2(password: password, salt: salt)
                return HMAC<SHA256>.isValidAuthenticationCode(
                    storedMac,
                    authenticating: checkpassDomain,
                    using: SymmetricKey(data: key)
                )
            }
        )
    }

    private static func derivePBKDF2(password: String, salt: Data) throws -> Data {
        let passwordBytes = Array(password.utf8)
        var derived = Data(count: keyLen)

        let status = derived.withUnsafeMutableBytes { derivedPtr -> Int32 in
            salt.withUnsafeBytes { saltPtr -> Int32 in
                CCKeyDerivationPBKDF(
                    CCPBKDFAlgorithm(kCCPBKDF2),
                    passwordBytes, passwordBytes.count,
                    saltPtr.bindMemory(to: UInt8.self).baseAddress, salt.count,
                    CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                    iterations,
                    derivedPtr.bindMemory(to: UInt8.self).baseAddress, keyLen
                )
            }
        }

        guard status == kCCSuccess else { throw CryptoEngineError.kdfFailure }
        return derived
    }
}
