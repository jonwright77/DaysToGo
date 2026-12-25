//
//  DeepSeekSettingsView.swift
//  DaysToGo
//
//  Lets the user add, test and remove their DeepSeek API key, choose how many stories
//  the digest has and what they're interested in, and clear stored summaries.
//

import SwiftUI

struct DeepSeekSettingsView: View {
    @State private var keyInput = ""
    @State private var maskedKey = DeepSeekKeyStore.maskedKey
    @State private var status: Status?
    @State private var isTesting = false
    @State private var storedCount = 0
    @State private var confirmingClear = false
    @AppStorage(NewsPreferences.storyCountKey) private var storyCount = NewsPreferences.defaultStoryCount
    @AppStorage(NewsPreferences.interestsKey) private var interests = ""

    private let cache = (ServiceContainer.shared.newsService as? DeepSeekNewsService)?.cache

    enum Status {
        case success(String)
        case failure(String)
    }

    var body: some View {
        Form {
            Section {
                if let maskedKey {
                    LabeledContent("Saved key", value: maskedKey)
                }
                SecureField(maskedKey == nil ? "Paste your API key" : "Replace key", text: $keyInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.body.monospaced())

                Button {
                    Task { await saveAndTest() }
                } label: {
                    HStack {
                        Text(maskedKey == nil ? "Save Key" : "Save New Key")
                        if isTesting {
                            Spacer()
                            ProgressView()
                        }
                    }
                }
                .disabled(keyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isTesting)

                if maskedKey != nil {
                    Button("Test Key") {
                        Task { await testSavedKey() }
                    }
                    .disabled(isTesting)

                    Button("Remove Key", role: .destructive) {
                        DeepSeekKeyStore.remove()
                        maskedKey = nil
                        status = nil
                    }
                }

                if let status {
                    switch status {
                    case .success(let message):
                        Label(message, systemImage: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    case .failure(let message):
                        Label(message, systemImage: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                    }
                }
            } header: {
                Text("API Key")
            } footer: {
                Text("Used to summarise real news stories from each reminder’s reflection day (found via GDELT and Wikipedia), prioritising the country in your profile. Get a key at platform.deepseek.com. The key is stored securely in the Keychain on this device only.")
            }

            Section {
                Stepper(value: $storyCount, in: NewsPreferences.storyCountRange) {
                    LabeledContent("Number of stories", value: "\(storyCount)")
                }

                TextField("e.g. football, space, technology, climate", text: $interests, axis: .vertical)
                    .lineLimit(3...6)
                    .onChange(of: interests) { _, newValue in
                        if newValue.count > NewsPreferences.maxInterestsLength {
                            interests = String(newValue.prefix(NewsPreferences.maxInterestsLength))
                        }
                    }
            } header: {
                Text("News Digest")
            } footer: {
                Text("Your interests are passed to DeepSeek so matching stories are given priority, alongside the day's biggest news. Changing these settings creates a new summary the next time you open a reminder.")
            }

            Section {
                LabeledContent("Stored summaries", value: "\(storedCount)")
                Button("Clear Stored Summaries", role: .destructive) {
                    confirmingClear = true
                }
                .disabled(storedCount == 0)
            } header: {
                Text("Storage")
            } footer: {
                Text("Summaries are saved so opening a reminder again doesn't use more API credit. Use the refresh button on a reminder to update a single day.")
            }
        }
        .navigationTitle("DeepSeek")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Clear all stored news summaries?", isPresented: $confirmingClear, titleVisibility: .visible) {
            Button("Clear Summaries", role: .destructive) {
                Task {
                    await cache?.removeAll()
                    await refreshCount()
                }
            }
        } message: {
            Text("They'll be generated again (using API credit) the next time you open each reminder.")
        }
        .task { await refreshCount() }
    }

    private func refreshCount() async {
        storedCount = await cache?.count ?? 0
    }

    private func saveAndTest() async {
        let key = keyInput.trimmingCharacters(in: .whitespacesAndNewlines)
        isTesting = true
        defer { isTesting = false }
        do {
            try await DeepSeekNewsService.validate(apiKey: key)
            DeepSeekKeyStore.save(key)
            maskedKey = DeepSeekKeyStore.maskedKey
            keyInput = ""
            status = .success("Key saved and working")
        } catch {
            status = .failure(error.localizedDescription)
        }
    }

    private func testSavedKey() async {
        guard let key = DeepSeekKeyStore.apiKey else { return }
        isTesting = true
        defer { isTesting = false }
        do {
            try await DeepSeekNewsService.validate(apiKey: key)
            status = .success("Key is working")
        } catch {
            status = .failure(error.localizedDescription)
        }
    }
}
