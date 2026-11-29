import SwiftUI
import UIKit

struct ReaderFeedbackView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var copied = false

    private var feedbackURL: URL {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = "zhangs.taq@gmail.com"
        components.queryItems = [URLQueryItem(name: "subject", value: ReaderLocalization.text("eBOOK 意见反馈"))]
        return components.url!
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("联系我") {
                    Button {
                        openURL(feedbackURL)
                    } label: { Label("zhangs.taq@gmail.com", systemImage: "envelope") }
                        .accessibilityIdentifier("feedback.email")
                    Button(ReaderLocalization.text(copied ? "已复制邮箱" : "复制邮箱"), systemImage: "doc.on.doc") {
                        UIPasteboard.general.string = "zhangs.taq@gmail.com"; copied = true
                    }.accessibilityIdentifier("feedback.copy")
                    Link(destination: URL(string: "https://zhang-shuo-portfolio.vercel.app/")!) {
                        Label("个人主页", systemImage: "arrow.up.right.square")
                    }.accessibilityIdentifier("feedback.homepage")
                }
            }
            .navigationTitle("意见反馈").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }.accessibilityIdentifier("feedback.dismiss")
                }
            }
        }
    }
}
