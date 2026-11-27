import SwiftUI
import UIKit
import os
let plog = Logger(subsystem: "run.handset.porchlight", category: "paste")

@main
struct PorchlightApp: App {
    var body: some Scene { WindowGroup { ChatView() } }
}

struct Message: Identifiable {
    let id = UUID()
    var text: String
    var image: UIImage?
    var mine: Bool
}

@MainActor @Observable
final class Chat {
    var messages: [Message] = [
        Message(text: "Are you back from the coast yet?", mine: false),
        Message(text: "Just got in. The light on the last morning was unreal.", mine: true),
        Message(text: "Send one! I want to see it.", mine: false),
    ]
}

struct ChatView: View {
    @State private var chat = Chat()
    @State private var draft = NSAttributedString()
    @State private var composerHeight: CGFloat = 36

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 8) {
                        Text("Today").font(.caption).foregroundStyle(.secondary).padding(.top, 12)
                        ForEach(chat.messages) { Bubble(message: $0).id($0.id) }
                    }
                    .padding(.horizontal, 12).padding(.bottom, 8)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: chat.messages.count) {
                    withAnimation { proxy.scrollTo(chat.messages.last?.id, anchor: .bottom) }
                }
            }
            composer
        }
        .background(Color(.systemBackground))
    }

    private var header: some View {
        HStack(spacing: 10) {
            Circle().fill(LinearGradient(colors: [.orange, .pink], startPoint: .top, endPoint: .bottom))
                .frame(width: 36, height: 36)
                .overlay(Text("S").font(.headline).foregroundStyle(.white))
            VStack(alignment: .leading, spacing: 1) {
                Text("Sam").font(.headline)
                Text("Porchlight").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(.bar)
    }

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 8) {
            ComposerField(text: $draft, height: $composerHeight)
                .frame(height: composerHeight)
                .padding(.horizontal, 10).padding(.vertical, 2)
                .background(RoundedRectangle(cornerRadius: 18).stroke(Color(.separator)))
            Button(action: send) {
                Image(systemName: "arrow.up.circle.fill").font(.system(size: 32))
            }
            .accessibilityLabel("Send")
            .disabled(draft.length == 0)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(.bar)
    }

    private func send() {
        var images: [UIImage] = []
        draft.enumerateAttribute(.attachment, in: NSRange(location: 0, length: draft.length)) { value, _, _ in
            if let a = value as? NSTextAttachment, let img = a.image ?? a.fileWrapper?.regularFileContents.flatMap(UIImage.init(data:)) {
                images.append(img)
            }
        }
        let text = draft.string.replacingOccurrences(of: "\u{FFFC}", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        for img in images { chat.messages.append(Message(text: "", image: img, mine: true)) }
        if !text.isEmpty { chat.messages.append(Message(text: text, mine: true)) }
        draft = NSAttributedString()
    }
}

struct Bubble: View {
    let message: Message
    var body: some View {
        HStack {
            if message.mine { Spacer(minLength: 60) }
            Group {
                if let img = message.image {
                    Image(uiImage: img).resizable().scaledToFill()
                        .frame(width: 220, height: 220 * min(img.size.height / max(img.size.width, 1), 1.4))
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .accessibilityLabel("Photo")
                } else {
                    Text(message.text)
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .foregroundStyle(message.mine ? .white : .primary)
                        .background(message.mine ? Color.accentColor : Color(.secondarySystemBackground),
                                    in: RoundedRectangle(cornerRadius: 18))
                }
            }
            if !message.mine { Spacer(minLength: 60) }
        }
    }
}

/// A text view that takes a pasted image inline, as a messaging composer does.
struct ComposerField: UIViewRepresentable {
    @Binding var text: NSAttributedString
    @Binding var height: CGFloat

    func makeUIView(context: Context) -> ImageTextView {
        let v = ImageTextView()
        v.font = .preferredFont(forTextStyle: .body)
        v.backgroundColor = .clear
        v.allowsEditingTextAttributes = true
        v.isScrollEnabled = true
        v.textContainerInset = UIEdgeInsets(top: 8, left: 0, bottom: 8, right: 0)
        v.delegate = context.coordinator
        v.accessibilityLabel = "Message"
        context.coordinator.placeholder(v)
        return v
    }

    func updateUIView(_ v: ImageTextView, context: Context) {
        // Sent: the draft was emptied, so empty the view too.
        if text.length == 0, v.attributedText.length > 0, !context.coordinator.showingPlaceholder {
            v.attributedText = NSAttributedString(string: "", attributes: [.font: v.font!, .foregroundColor: UIColor.label])
            if !v.isFirstResponder { context.coordinator.placeholder(v) }
            context.coordinator.resize(v)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    @MainActor final class Coordinator: NSObject, UITextViewDelegate {
        var parent: ComposerField
        var showingPlaceholder = false
        init(_ p: ComposerField) { parent = p }

        func placeholder(_ v: UITextView) {
            showingPlaceholder = true
            v.attributedText = NSAttributedString(string: "Message", attributes: [.font: v.font!, .foregroundColor: UIColor.placeholderText])
        }
        func textViewDidBeginEditing(_ v: UITextView) {
            if showingPlaceholder {
                showingPlaceholder = false
                v.attributedText = NSAttributedString(string: "", attributes: [.font: v.font!])
                v.typingAttributes = [.font: v.font!, .foregroundColor: UIColor.label]
            }
        }
        func textViewDidEndEditing(_ v: UITextView) {
            if v.attributedText.length == 0 { placeholder(v) }
        }
        func textViewDidChange(_ v: UITextView) {
            shrinkAttachments(v)
            parent.text = v.attributedText
            resize(v)
        }
        func resize(_ v: UITextView) {
            let h = min(max(v.sizeThatFits(CGSize(width: v.bounds.width, height: .greatestFiniteMagnitude)).height, 36), 160)
            if abs(parent.height - h) > 0.5 { DispatchQueue.main.async { self.parent.height = h } }
        }
        /// Show a pasted photo as a thumbnail, not at full size.
        func shrinkAttachments(_ v: UITextView) {
            let s = v.textStorage
            s.enumerateAttribute(.attachment, in: NSRange(location: 0, length: s.length)) { value, _, _ in
                guard let a = value as? NSTextAttachment else { return }
                let size = a.image?.size ?? CGSize(width: 1, height: 1)
                let w: CGFloat = 120, h = w * size.height / max(size.width, 1)
                if a.bounds.width != w { a.bounds = CGRect(x: 0, y: 0, width: w, height: h) }
            }
        }
    }
}

/// Pastes an image from the pasteboard inline, which a plain UITextView
/// won't offer.
final class ImageTextView: UITextView {
    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        if action == #selector(paste(_:)) {
            plog.log("canPaste images=\(UIPasteboard.general.hasImages) types=\(UIPasteboard.general.types, privacy: .public)")
            if UIPasteboard.general.hasImages { return true }
        }
        return super.canPerformAction(action, withSender: sender)
    }

    override func paste(_ sender: Any?) {
        plog.log("paste called")
        guard let image = UIPasteboard.general.image else { return super.paste(sender) }
        let attachment = NSTextAttachment(image: image)
        let w: CGFloat = 120
        attachment.bounds = CGRect(x: 0, y: 0, width: w, height: w * image.size.height / max(image.size.width, 1))
        let insert = NSMutableAttributedString(attachment: attachment)
        insert.addAttributes([.font: font ?? .preferredFont(forTextStyle: .body)], range: NSRange(location: 0, length: insert.length))
        let at = selectedRange
        textStorage.replaceCharacters(in: at, with: insert)
        selectedRange = NSRange(location: at.location + insert.length, length: 0)
        delegate?.textViewDidChange?(self)
    }
}
