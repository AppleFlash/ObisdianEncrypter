//
//  MainView.swift
//  ObsidianEncrypter
//
//  Created by Sedinkin on 03.02.2024.
//

import SwiftUI

struct MainView: View {
    private let presenter: MainViewPresenter
    @ObservedObject var state: MainState

    init(presenter: MainViewPresenter, state: MainState) {
        self.presenter = presenter
        self.state = state
    }

    var body: some View {
        Form {
            Section("Repositories") {
                pathRow(
                    label: "Git repository",
                    path: state.gitRepoPath,
                    systemImage: "externaldrive.badge.checkmark",
                    folder: .git
                )
                pathRow(
                    label: "Obsidian vault",
                    path: state.vaultRepoPath,
                    systemImage: "book.closed",
                    folder: .vault
                )
            }

            Section("Security") {
                LabeledContent("Password") {
                    HStack(spacing: 8) {
                        SecureField("", text: $state.password)
                        Button("Use Keychain") {
                            presenter.useKeychainPassowrd()
                        }
                        .buttonStyle(.borderless)
                        .foregroundStyle(Color.accentColor)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .safeAreaInset(edge: .bottom) {
            actionBar
        }
        .frame(minWidth: 500, minHeight: 320)
        .alert("Error", isPresented: errorPresented) {
            Button("OK") { presenter.invalidateError() }
        } message: {
            if let error = state.dirError {
                Text(error.localizedDescription)
            }
        }
        .alert(state.meta.actionSuccessMessage, isPresented: $state.needShowSyncedAlert) {
            Button("OK") { presenter.invalidateActionState() }
        }
    }

    private var errorPresented: Binding<Bool> {
        Binding(
            get: { state.dirError != nil },
            set: { if !$0 { presenter.invalidateError() } }
        )
    }

    private var actionBar: some View {
        HStack(spacing: 12) {
            if case let .inProgress(message) = state.progressState {
                ProgressView()
                    .scaleEffect(0.75)
                Text(message)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(state.meta.actionTitle) {
                Task { await presenter.doAction() }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!presenter.isActionAvailable())
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(.bar)
    }

    @ViewBuilder
    private func pathRow(label: String, path: String, systemImage: String, folder: Folder) -> some View {
        LabeledContent(label) {
            HStack(spacing: 8) {
                if path.isEmpty {
                    Text("Not selected")
                        .foregroundStyle(.secondary)
                } else {
                    Label {
                        Text(URL(fileURLWithPath: path).lastPathComponent)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    } icon: {
                        Image(systemName: systemImage)
                            .foregroundStyle(Color.accentColor)
                    }
                    .help(path)
                }
                Spacer()
                Button("Choose…") {
                    presenter.showFolderPrompt(folder)
                }
                .buttonStyle(.borderless)
            }
        }
    }
}

#if DEBUG
struct EncryptView_Preview: PreviewProvider {
    static var previews: some View {
        let state = MainState(
            meta: MainState.Meta(
                actionPasswordTitle: "Test action pass",
                actionPlaceholder: "Test pass placeholder",
                actionTitle: "Test action title",
                actionSuccessMessage: "Test success message"
            )
        )
        MainView(
            presenter: .stub(),
            state: state
        )
    }
}
#endif
