import SwiftUI
import UIKit

struct ReaderLicensesView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(ReaderLicenseNotice.allCases) { notice in
                NavigationLink {
                    ReaderLicenseTextView(notice: notice)
                        .navigationTitle(notice.title)
                        .navigationBarTitleDisplayMode(.inline)
                } label: {
                    Text(notice.title)
                }.accessibilityIdentifier("licenses.notice.\(notice.rawValue)")
            }
            .navigationTitle("开源许可")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }.accessibilityIdentifier("licenses.dismiss")
                }
            }
        }
    }
}

private enum ReaderLicenseNotice: String, CaseIterable, Identifiable {
    case suxin, pypinyin, onnxruntime, thirdParty, integration, kindle

    var id: String { rawValue }
    var title: String {
        switch self {
        case .suxin: return "Suxin-Light"
        case .pypinyin: return "pypinyin"
        case .onnxruntime: return "ONNX Runtime"
        case .thirdParty: return ReaderLocalization.text("ONNX Runtime 第三方声明")
        case .integration: return ReaderLocalization.text("集成与源码说明")
        case .kindle: return "Foliate.js"
        }
    }
    var resource: (directory: String, name: String, fileExtension: String?) {
        switch self {
        case .suxin: return ("Suxin", "author-LICENSE", "txt")
        case .pypinyin: return ("Suxin", "pypinyin-LICENSE", "txt")
        case .onnxruntime: return ("NativeNotices", "ONNXRuntime-LICENSE", "txt")
        case .thirdParty: return ("NativeNotices", "ONNXRuntime-ThirdPartyNotices", "txt")
        case .integration: return ("NativeNotices", "Integration-NOTICE", "md")
        case .kindle: return ("Kindle", "LICENSE", nil)
        }
    }
    var text: String {
        let file = resource
        guard let url = Bundle.main.url(forResource: file.name, withExtension: file.fileExtension,
                                        subdirectory: file.directory),
              let contents = try? String(contentsOf: url, encoding: .utf8) else {
            return ReaderLocalization.text("无法读取随 App 提供的许可文本。")
        }
        if self == .kindle,
           let notice = Bundle.main.url(forResource: "NOTICE", withExtension: "md", subdirectory: "Kindle"),
           let source = try? String(contentsOf: notice, encoding: .utf8) {
            return contents + "\n\n" + source
        }
        return contents
    }
}

private struct ReaderLicenseTextView: UIViewRepresentable {
    let notice: ReaderLicenseNotice

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.isEditable = false
        view.isSelectable = true
        view.alwaysBounceVertical = true
        view.font = .preferredFont(forTextStyle: .body)
        view.adjustsFontForContentSizeCategory = true
        view.textColor = .label
        view.backgroundColor = .systemBackground
        view.textContainerInset = UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
        // Native detection makes source URLs user-openable. Reading the bundled
        // plain text, including the large third-party notice, needs no network.
        view.dataDetectorTypes = [.link]
        view.text = notice.text
        view.accessibilityIdentifier = "licenses.text"
        view.accessibilityLabel = notice.title
        return view
    }

    func updateUIView(_ uiView: UITextView, context: Context) {}
}
