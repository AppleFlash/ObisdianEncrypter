//
//  NewCheckpassFileView.swift
//  ObsidianEncrypter
//
//  Created by Sedinkin on 13.02.2024.
//

import SwiftUI

struct NewCheckpassFileView: View {
    @ObservedObject private var state: NewCheckpassState
    private let presenter: NewCheckpassFilePresenter

    init(state: NewCheckpassState, presenter: NewCheckpassFilePresenter) {
        self.state = state
        self.presenter = presenter
    }

    var body: some View {
        if state.gitRepoPath != nil {
            Form {
                Section {
                    SecureField("Password", text: $state.checkfilePass)
                    SecureField("Confirm password", text: $state.checkfilePassRepeat)
                } header: {
                    Text("Passfile Password")
                } footer: {
                    Text("A passfile is stored in your Git repository and verifies the encryption password on each sync.")
                        .font(.footnote)
                }
            }
            .formStyle(.grouped)
            .safeAreaInset(edge: .bottom) {
                HStack {
                    Spacer()
                    Button("Create Passfile") {
                        Task { await presenter.createNewCheckpassFile() }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(!state.isReadyToCreate)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
                .background(.bar)
            }
            .alert("Passfile Created", isPresented: $state.needShowSavedAlert) {
                Button("OK") { presenter.invalidateSaveState() }
            } message: {
                Text("Password saved to Keychain.")
            }
        } else {
            VStack(spacing: 12) {
                Image(systemName: "folder.badge.questionmark")
                    .font(.system(size: 48))
                    .foregroundStyle(.secondary)
                Text("Git Repository Required")
                    .font(.headline)
                Text("Select a Git repository in the Encrypt tab first.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
