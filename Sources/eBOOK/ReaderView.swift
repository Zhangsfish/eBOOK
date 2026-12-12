import SwiftUI
import AVFoundation

struct ReaderView: View {
    let bookID: UUID
    @EnvironmentObject private var library: LibraryModel
    @EnvironmentObject private var speech: SpeechController
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @AppStorage("ebook.lastOpenedBook") private var lastOpened = ""
    @State private var document: BookDocument?
    @State private var jump = ReaderJump(block: 0)
    @State private var current = ReadingAnchor()
    @State private var showingTOC = false
    @State private var showingSettings = false
    @State private var showingSpeech = false
    @State private var hasText = false
    @State private var showingControls = false
    @State private var showingVoiceSettings = false
    @State private var loadError: String?
    @State private var tocQuery = ""

    var body: some View {
        Group {
            if let document, let storage = library.storage {
                ZStack(alignment: .bottomTrailing) {
                    Group {
                        if library.state.preferences.readingMode == .horizontal {
                            ReaderPages(document: document, storage: storage, bookID: bookID,
                                preferences: library.state.preferences, jump: jump,
                                onPosition: { moved($0, document: document) }, onError: { loadError = $0 })
                        } else {
                            ReaderTable(document: document, storage: storage, bookID: bookID,
                                preferences: library.state.preferences, jump: jump,
                                onPosition: { moved($0, document: document) }, onError: { loadError = $0 })
                        }
                    }
                    // Keep the text viewport stable when controls appear/disappear.
                    // The quiet bottom margin also keeps the entry off the text.
                    .padding(.bottom, 44)
                    if showingControls {
                        readingControls(document)
                            .zIndex(1)
                    } else {
                        Button { showingControls = true } label: {
                            Image(systemName: "ellipsis")
                                .font(.system(size: 16, weight: .regular))
                                .foregroundStyle(Color(library.state.preferences.theme.foreground)
                                    .opacity(colorSchemeContrast == .increased ? 1 : 0.60))
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("阅读控制")
                        .accessibilityHint("显示阅读选项和进度")
                        .accessibilityIdentifier("reader.controls")
                        .padding(.trailing, 8)
                    }
                }
                .background(Color(library.state.preferences.theme.background).ignoresSafeArea())
            } else if let loadError {
                ContentUnavailableView {
                    Label("无法打开书籍", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(loadError)
                } actions: {
                    Button("返回书架") { dismiss() }.accessibilityIdentifier("reader.back")
                }
            } else {
                VStack(spacing: 16) {
                    ProgressView("正在打开…")
                    Button("返回书架") { dismiss() }.accessibilityIdentifier("reader.back")
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .statusBarHidden(true)
        .preferredColorScheme(library.state.preferences.theme == .dark ? .dark : .light)
        .sheet(isPresented: $showingTOC) { toc }
        .sheet(isPresented: $showingSettings) { ReaderSettings(library: library, speech: speech, hasText: hasText) }
        .sheet(isPresented: $showingSpeech) {
            if let document, let storage = library.storage {
                NavigationStack {
                    ScrollView {
                        playback(document, storage: storage).padding(.vertical)
                    }
                    .navigationTitle("朗读")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("收起") { showingSpeech = false }
                                .accessibilityIdentifier("speech.dismiss")
                        }
                    }
                }
                .sheet(isPresented: $showingVoiceSettings) {
                    ReaderSettings(library: library, speech: speech, listeningOnly: true)
                        .presentationDetents([.medium, .large])
                }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }
        }
        .task {
            guard document == nil else { return }
            let id = bookID
            do {
                guard let storage = library.storage else { throw ReaderError.invalid("无法打开书籍") }
                let loaded = try await Task.detached(priority: .userInitiated) {
                    try storage.document(for: id)
                }.value
                guard !Task.isCancelled else { return }
                guard let record = library.record(id), !loaded.blocks.isEmpty else {
                    throw ReaderError.invalid("正文索引损坏。")
                }
                current = loaded.restoredAnchor(record.reading)
                navigate(to: current)
                hasText = loaded.nextTextBlock(from: 0) != nil
                document = loaded
                lastOpened = id.uuidString
            } catch { if !Task.isCancelled { loadError = error.localizedDescription } }
        }
        .onDisappear { library.persist() }
        .alert("正文读取失败", isPresented: Binding(get: { document != nil && loadError != nil }, set: { if !$0 { loadError = nil } })) {
            Button("好") { loadError = nil }
        } message: { Text(loadError ?? "") }
    }

    private func navigate(to anchor: ReadingAnchor) {
        jump = ReaderJump(block: anchor.block, fraction: anchor.fraction, utf16Offset: anchor.utf16Offset)
    }

    private func moved(_ anchor: ReadingAnchor, document: BookDocument) {
        current = anchor
        library.updateReading(bookID, anchor: anchor, progress: document.progress(at: anchor))
    }

    private func readingControls(_ document: BookDocument) -> some View {
        VStack(spacing: 0) {
            Text(document.tocEntry(atBlock: current.block)?.title ?? document.title)
                .font(.caption.weight(.medium)).lineLimit(1).truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 10).padding(.bottom, 3).padding(.horizontal, 6)
                .accessibilityIdentifier("reader.chapter")
            HStack(spacing: 16) {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left").frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                }.accessibilityLabel("返回书架").accessibilityIdentifier("reader.back")
                if hasText {
                    Button {
                        showingControls = false; showingSpeech = true
                    } label: {
                        Image(systemName: speech.book?.id == bookID && speech.status == .playing ? "speaker.wave.2.fill" : "speaker.wave.2")
                            .frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                    }.accessibilityLabel("朗读控制").accessibilityIdentifier("reader.speech")
                }
                Button {
                    tocQuery = ""
                    showingControls = false; showingTOC = true
                } label: {
                    Image(systemName: "list.bullet").frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                }.accessibilityLabel("目录").accessibilityIdentifier("reader.toc")
                Button {
                    showingControls = false; showingSettings = true
                } label: {
                    Image(systemName: "textformat.size").frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                }.accessibilityLabel("阅读设置").accessibilityIdentifier("reader.settings")
            }.font(.system(size: 18, weight: .regular))
            HStack(spacing: 8) {
                Text("\(Int(document.progress(at: current) * 100))%")
                    .monospacedDigit().accessibilityIdentifier("reader.progress")
                ReaderProgressSlider(value: Binding(get: { document.progress(at: current) }, set: {
                    navigate(to: document.readingAnchor(atProgress: $0))
                }), color: library.state.preferences.theme.foreground,
                    increasedContrast: colorSchemeContrast == .increased)
                .frame(maxWidth: .infinity).frame(height: 44)
                #if DEBUG
                // Internal storage chunks aren't page numbers. Expose them only
                // for restoration checks in the isolated UI test harness.
                if ProcessInfo.processInfo.arguments.contains("--uitesting") {
                    Text("\(current.block + 1)/\(document.blocks.count)")
                        .monospacedDigit().accessibilityIdentifier("reader.anchor")
                }
                #endif
                Button { showingControls = false } label: {
                    Image(systemName: "ellipsis").font(.system(size: 16))
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }.accessibilityLabel("收起阅读控制").accessibilityIdentifier("reader.controls.dismiss")
            }.font(.caption2)
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color(library.state.preferences.theme.foreground)
            .opacity(colorSchemeContrast == .increased ? 1 : 0.84))
        .padding(.leading, 16).padding(.trailing, 8)
        .frame(maxWidth: 660)
        .background(Color(library.state.preferences.theme.background).ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Divider() }
        .frame(maxWidth: .infinity)
    }

    private var toc: some View {
        let currentEntryID = document?.tocEntry(atBlock: current.block)?.id
        return NavigationStack {
            ScrollViewReader { proxy in
                List {
                    if let document {
                        let matches = document.toc.filter { tocQuery.isEmpty || $0.title.localizedStandardContains(tocQuery) }
                        if document.toc.isEmpty {
                            Text("暂无目录").foregroundStyle(.secondary)
                        } else if matches.isEmpty {
                            Text("未找到章节").foregroundStyle(.secondary).accessibilityIdentifier("toc.empty")
                        }
                        ForEach(matches) { entry in
                            Button {
                                jump = ReaderJump(block: entry.block); showingTOC = false
                            } label: {
                                HStack {
                                    Text(entry.title)
                                        .fontWeight(entry.id == currentEntryID ? .semibold : .regular)
                                        .padding(.leading, CGFloat(min(5, max(0, entry.depth))) * 14)
                                        .foregroundStyle(.primary)
                                    Spacer(minLength: 12)
                                    if entry.id == currentEntryID {
                                        Image(systemName: "checkmark").foregroundStyle(.tint)
                                            .accessibilityHidden(true)
                                    }
                                }
                            }
                            .listRowBackground(entry.id == currentEntryID ? ReaderPalette.accent.opacity(0.11) : Color.clear)
                            .id(entry.id)
                            .accessibilityIdentifier("toc.entry.\(entry.id)")
                            .accessibilityValue(entry.id == currentEntryID ? ReaderLocalization.text("当前阅读章节") : "")
                            .accessibilityAddTraits(entry.id == currentEntryID ? .isSelected : [])
                        }
                    }
                }
                .listStyle(.plain)
                .accessibilityIdentifier("toc.list")
                .task {
                    // Let the sheet's list register its rows before scrolling.
                    // Run once per presentation, so browsing the TOC stays free.
                    await Task.yield()
                    if let currentEntryID { proxy.scrollTo(currentEntryID, anchor: .center) }
                }
                .onChange(of: tocQuery) { _, query in
                    if query.isEmpty, let currentEntryID { proxy.scrollTo(currentEntryID, anchor: .center) }
                }
                .navigationTitle("目录")
                .searchable(text: $tocQuery, placement: .navigationBarDrawer(displayMode: .always), prompt: "查找章节")
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("完成") { showingTOC = false } } }
            }
        }
    }

    private func playback(_ document: BookDocument, storage: BookStorage) -> some View {
        let active = speech.book?.id == bookID
        let playing = active && speech.status == .playing
        let position = active ? speech.position : library.record(bookID)?.listening ?? TextPosition()
        return VStack(spacing: 14) {
            HStack(spacing: 16) {
                if let book = library.record(bookID) {
                    ShelfArtwork(book: book).frame(width: 50)
                }
                VStack(alignment: .leading, spacing: 5) {
                    Text(document.title).font(.system(.headline, design: .serif)).lineLimit(2)
                    if let chapter = document.tocEntry(atBlock: position.block) {
                        Text(chapter.title).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Label(active ? speech.status.title : ReaderLocalization.text("未播放"), systemImage: "waveform")
                        .font(.caption.weight(.medium)).foregroundStyle(ReaderPalette.accent)
                        .accessibilityIdentifier("speech.status")
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            if active && speech.preparing { ProgressView("正在准备朗读…").font(.caption) }
            if active, let notice = speech.notice {
                Text(notice).font(.caption).foregroundStyle(.secondary).accessibilityIdentifier("speech.notice")
            }
            HStack(spacing: 0) {
                Button { ensureSpeech(document, storage); speech.skipChapter(-1) } label: {
                    Image(systemName: "backward.end.fill").frame(width: 44, height: 44)
                }.accessibilityLabel("上一章")
                Spacer(minLength: 0)
                Button { ensureSpeech(document, storage); speech.skipParagraph(-1) } label: {
                    Image(systemName: "gobackward").frame(width: 44, height: 44)
                }.accessibilityLabel("上一段")
                Spacer(minLength: 0)
                Button {
                    ensureSpeech(document, storage)
                    if speech.status == .playing { speech.pause() } else { speech.play() }
                } label: {
                    Image(systemName: playing ? "pause.fill" : "play.fill")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(ReaderPalette.paper)
                        .frame(width: 60, height: 60)
                        .background(ReaderPalette.accent, in: Circle())
                }
                .accessibilityLabel(ReaderLocalization.text(playing ? "暂停" : "朗读"))
                .accessibilityIdentifier("speech.play")
                Spacer(minLength: 0)
                Button { ensureSpeech(document, storage); speech.skipParagraph(1) } label: {
                    Image(systemName: "goforward").frame(width: 44, height: 44)
                }.accessibilityLabel("下一段")
                Spacer(minLength: 0)
                Button { ensureSpeech(document, storage); speech.skipChapter(1) } label: {
                    Image(systemName: "forward.end.fill").frame(width: 44, height: 44)
                }.accessibilityLabel("下一章")
            }
            .font(.title3).buttonStyle(.plain)
            if playing, let name = speech.activeVoiceName {
                Text(name).font(.caption).foregroundStyle(.secondary)
                    .accessibilityLabel(ReaderLocalization.format("当前语音：%@", name))
                    .accessibilityIdentifier("speech.activeVoice")
            }
            Divider()
            VStack(spacing: 0) {
                Button {
                    ensureSpeech(document, storage)
                    let length = document.blocks[current.block].utf16Count
                    let offset = current.utf16Offset ?? Int(Double(length) * current.fraction)
                    let wasPlaying = speech.status == .playing
                    speech.seek(TextPosition(block: current.block, utf16Offset: offset))
                    if !wasPlaying { speech.play() }
                } label: {
                    Label("从当前阅读位置开始朗读", systemImage: "play.square")
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                if active {
                    Button {
                        navigate(to: document.readingAnchor(at: speech.position))
                        showingSpeech = false
                    } label: {
                        Label("查看听书位置", systemImage: "book")
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                }
                Button { showingVoiceSettings = true } label: {
                    HStack {
                        Label("语音与语速", systemImage: "slider.horizontal.3")
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption)
                    }.frame(minHeight: 44).contentShape(Rectangle())
                }.accessibilityIdentifier("speech.settings")
            }.font(.subheadline)
        }.frame(maxWidth: 460).padding(.horizontal, 24)
    }
    private func ensureSpeech(_ document: BookDocument, _ storage: BookStorage) {
        if let record = library.record(bookID) { speech.load(record, document: document, storage: storage) }
    }
}

struct ReaderSettings: View {
    private let library: LibraryModel
    private let speech: SpeechController
    private let listeningOnly: Bool
    private let hasText: Bool
    @Environment(\.dismiss) private var dismiss
    @State private var preferences: ReaderPreferences
    @State private var voiceChoices: [VoiceDescriptor] = []
    @State private var voiceNames: [String: String] = [:]

    init(library: LibraryModel, speech: SpeechController, listeningOnly: Bool = false, hasText: Bool = true) {
        self.hasText = hasText
        self.listeningOnly = listeningOnly
        self.library = library
        self.speech = speech
        // Listening progress changes often while this menu is open. Keep the
        // settings form subscribed only to its own editable preference values.
        _preferences = State(initialValue: library.state.preferences)
    }
    var body: some View {
        NavigationStack {
            Form {
                if !listeningOnly {
                    Section("阅读") {
                        LabeledContent("字号", value: "\(Int(preferences.fontSize))").monospacedDigit()
                        Slider(value: setting(\.fontSize), in: 14...36, step: 1).accessibilityLabel("字号").accessibilityIdentifier("settings.font")
                        LabeledContent("行距", value: "\(Int(preferences.lineSpacing))").monospacedDigit()
                        Slider(value: setting(\.lineSpacing), in: 0...24, step: 1).accessibilityLabel("行距")
                        Picker("主题", selection: setting(\.theme)) {
                            ForEach(ReaderTheme.allCases, id: \.self) { Text($0.title).tag($0) }
                        }.pickerStyle(.segmented).accessibilityIdentifier("settings.theme")
                    }
                }
                if hasText {
                    Section("朗读") {
                        if preferences.voiceIdentifier == SuxinSpeechProvider.voiceID {
                            LabeledContent("苏心语速", value: String(format: "%.2f×", preferences.suxinRate))
                            Slider(value: Binding(get: { Double(preferences.suxinRate) }, set: {
                                update(Float($0), at: \.suxinRate, affectsSpeech: true)
                            }), in: 0.5...2, step: 0.05).accessibilityLabel("苏心朗读语速").accessibilityIdentifier("settings.suxinRate")
                        } else {
                            LabeledContent("语速", value: String(format: "%.2f", preferences.speechRate))
                            Slider(value: Binding(get: { Double(preferences.speechRate) }, set: {
                                update(Float($0), at: \.speechRate, affectsSpeech: true)
                            }), in: 0.35...0.65, step: 0.025).accessibilityLabel("朗读语速").accessibilityIdentifier("settings.speechRate")
                        }
                        Picker("语音", selection: Binding(get: { preferences.voiceIdentifier ?? "" }, set: {
                            update($0.isEmpty ? nil : $0, at: \.voiceIdentifier, affectsSpeech: true)
                        })) {
                            Text("默认语音").tag("")
                            ForEach(voiceChoices) { Text(voiceNames[$0.id] ?? $0.name).tag($0.id) }
                            if let selected = preferences.voiceIdentifier,
                               !voiceChoices.contains(where: { $0.id == selected }) {
                                Text("语音不可用").tag(selected)
                            }
                        }.accessibilityIdentifier("settings.voice")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(ReaderPalette.paper)
            .navigationTitle(ReaderLocalization.text(listeningOnly ? "语音与语速" : "阅读设置"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("完成") { dismiss() } } }
        }
        .onAppear(perform: reloadVoices)
        .onReceive(NotificationCenter.default.publisher(for: AVSpeechSynthesizer.availableVoicesDidChangeNotification)
            .receive(on: RunLoop.main)) { _ in reloadVoices() }
    }
    private func reloadVoices() {
        let choices = speech.provider.voices.filter { $0.language.hasPrefix("zh") || $0.language.hasPrefix("en") }
        var names: [String: String] = [:]
        for voice in choices {
            if voice.id == SuxinSpeechProvider.voiceID { names[voice.id] = voice.name; continue }
            let language = Locale.current.localizedString(forIdentifier: voice.language) ?? voice.language
            var parts = ["Apple", voice.name, language]
            if let systemVoice = AVSpeechSynthesisVoice(identifier: voice.id) {
                switch systemVoice.quality {
                case .enhanced: parts.append(ReaderLocalization.text("增强"))
                case .premium: parts.append(ReaderLocalization.text("优质"))
                default: break
                }
            }
            names[voice.id] = parts.joined(separator: " · ")
        }
        if voiceChoices.map(\.id) != choices.map(\.id) || voiceNames != names {
            voiceChoices = choices; voiceNames = names
        }
    }
    private func setting<T>(_ keyPath: WritableKeyPath<ReaderPreferences, T>) -> Binding<T> {
        Binding(get: { preferences[keyPath: keyPath] }, set: { update($0, at: keyPath) })
    }

    private func update<T>(_ value: T, at keyPath: WritableKeyPath<ReaderPreferences, T>, affectsSpeech: Bool = false) {
        var selection = library.state.preferences
        selection[keyPath: keyPath] = value
        if affectsSpeech { speech.updatePreferences(selection) }
        else { library.setPreferences(selection) }
        preferences = library.state.preferences
    }
}
