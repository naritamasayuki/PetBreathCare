import SwiftUI

/// FormSubmit を用いた完全匿名フィードバック送信画面
struct FeedbackView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var category: FeedbackCategory = .featureRequest
    @State private var message: String = ""
    @State private var isSending: Bool = false
    @State private var didSend: Bool = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(String(localized: "feedback.category", defaultValue: "種別"), selection: $category) {
                        ForEach(FeedbackCategory.allCases) { item in
                            Text(item.localizedLabel).tag(item)
                        }
                    }

                    TextEditor(text: $message)
                        .frame(minHeight: 150)
                        .accessibilityLabel(String(localized: "feedback.message.label", defaultValue: "ご要望・不具合の内容"))
                } footer: {
                    Text(String(localized: "feedback.privacy.note", defaultValue: "このフォームは完全匿名です。お名前・メールアドレス・ペット情報・記録データ・位置情報は一切送信されません。"))
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                            .font(.footnote)
                    }
                }

                Section {
                    Button {
                        Task { await sendFeedback() }
                    } label: {
                        HStack {
                            Spacer()
                            if isSending {
                                ProgressView()
                            } else {
                                Text(String(localized: "feedback.action.send", defaultValue: "送信する"))
                                    .fontWeight(.semibold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(isSending || message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .navigationTitle(String(localized: "feedback.title", defaultValue: "匿名フィードバック"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "common.close", defaultValue: "閉じる")) {
                        dismiss()
                    }
                }
            }
            .alert(
                String(localized: "feedback.sent.title", defaultValue: "送信しました"),
                isPresented: $didSend
            ) {
                Button(String(localized: "common.ok", defaultValue: "OK")) {
                    dismiss()
                }
            } message: {
                Text(String(localized: "feedback.sent.message", defaultValue: "ご意見ありがとうございます。今後の改善に役立てます。"))
            }
        }
    }

    private func sendFeedback() async {
        isSending = true
        errorMessage = nil
        defer { isSending = false }

        do {
            try await FeedbackService.submit(category: category, message: message)
            didSend = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
