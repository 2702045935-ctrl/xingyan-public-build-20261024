import SwiftUI

struct FavoriteNoteComposeSheet: View {
    typealias SaveHandler = (String, String, Bool) -> Void

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    let editingId: String
    let initial: String
    let onSaved: SaveHandler

    @State private var titleText = ""
    @State private var bodyText = ""
    @State private var busy = false
    @State private var msg = ""
    @FocusState private var focused: Bool
    @State private var showPic = false
    @State private var showCamera = false
    @State private var picBusy = false
    @State private var pics: [String] = []
    @State private var bodyStyle = 0
    @State private var showLinkPrompt = false
    @State private var linkTitle = ""
    @State private var linkURL = ""

    init(editingId: String = "", initial: String = "", onSaved: @escaping SaveHandler) {
        self.editingId = editingId
        self.initial = initial
        self.onSaved = onSaved

        var body: [String] = []
        var imgs: [String] = []
        var style = 0
        for line in initial.components(separatedBy: "\n") {
            if line.hasPrefix("[图]") {
                imgs.append(String(line.dropFirst(3)))
            } else if line.hasPrefix("[样式]"),
                      let value = Int(line.dropFirst(4)),
                      (0...2).contains(value) {
                style = value
            } else {
                body.append(line)
            }
        }
        while body.first?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true {
            body.removeFirst()
        }
        let title = body.first ?? ""
        _titleText = State(initialValue: title.trimmingCharacters(in: .whitespacesAndNewlines))
        _bodyText = State(initialValue: body.dropFirst().joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines))
        _pics = State(initialValue: imgs)
        _bodyStyle = State(initialValue: style)
    }

    private var canSave: Bool {
        !titleText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !bodyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !pics.isEmpty
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                TextField(Tr("标题"), text: $titleText, axis: .vertical)
                    .font(.title2.weight(.semibold))
                    .lineLimit(1...3)
                    .padding(.horizontal, 18)
                    .padding(.top, 12)
                    .submitLabel(.next)
                    .onSubmit { focused = true }

                Divider().padding(.horizontal, 18)

                ZStack(alignment: .topLeading) {
                    if bodyText.isEmpty {
                        Text(Tr("开始输入…"))
                            .font(.body)
                            .foregroundStyle(.tertiary)
                            .padding(.horizontal, 18)
                            .padding(.top, 12)
                            .allowsHitTesting(false)
                    }
                    TextEditor(text: $bodyText)
                        .font(bodyStyle == 1
                              ? .title2.weight(.semibold)
                              : (bodyStyle == 2
                                 ? .body.monospaced()
                                 : .body))
                        .scrollContentBackground(.hidden)
                        .padding(.horizontal, 13)
                        .padding(.top, 4)
                        .focused($focused)
                        .scrollDismissesKeyboard(.interactively)
                }

                if !pics.isEmpty {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 8)], spacing: 8) {
                        ForEach(pics, id: \.self) { p in
                            ZStack(alignment: .topTrailing) {
                                RemoteImage(path: p, mode: .fill, maxSide: 600)
                                    .frame(height: 88)
                                    .frame(maxWidth: .infinity)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                Button { pics.removeAll { $0 == p } } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 17))
                                        .foregroundColor(.white)
                                        .shadow(color: .black.opacity(0.35), radius: 1.5)
                                        .padding(4)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                    .padding(.bottom, 12)
                }
            }
            .background(C.pageBg)
            .navigationTitle(editingId.isEmpty ? Tr("新建备忘录") : Tr("编辑备忘录"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Tr("取消")) { dismiss() }
                        .disabled(busy)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task { await save() }
                    } label: {
                        if busy {
                            ProgressView()
                        } else {
                            Text(Tr("完成")).fontWeight(.semibold)
                        }
                    }
                    .disabled(busy || !canSave)
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 0) {
                    if !msg.isEmpty {
                        Text(msg)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 18)
                            .padding(.bottom, 6)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 7) {
                            noteTool("checklist", Tr("清单")) { insertChecklist() }
                            noteTool("tablecells", Tr("表格")) { insertTable() }
                            noteTool("camera", Tr("相机")) { showCamera = true }
                                .disabled(picBusy)
                            noteTool("photo", Tr("照片")) { showPic = true }
                                .disabled(picBusy)
                            noteTool("list.bullet", Tr("项目符号")) {
                                insertBullet()
                            }
                            Menu {
                                Button(Tr("正文")) { bodyStyle = 0 }
                                Button(Tr("标题")) { bodyStyle = 1 }
                                Button(Tr("等宽")) { bodyStyle = 2 }
                            } label: {
                                Image(systemName: "textformat")
                                    .font(.system(size: 18, weight: .medium))
                                    .frame(width: 42, height: 38)
                                    .contentShape(Rectangle())
                            }
                            .accessibilityLabel(Tr("文字格式"))
                            noteTool("link", Tr("链接")) {
                                linkTitle = ""
                                linkURL = ""
                                showLinkPrompt = true
                            }
                            noteTool("minus", Tr("分隔线")) { insertSeparator() }
                        }
                        .padding(.horizontal, 14)
                    }
                    .frame(height: 44)

                    Divider()

                    HStack {
                        if picBusy {
                            ProgressView()
                                .controlSize(.small)
                        }
                        Spacer()
                        Text("\((titleText + bodyText).count) / 20000")
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 7)
                }
                .background(C.navBg)
            }
        }
        .task {
            if editingId.isEmpty {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { focused = true }
            }
        }
        .sheet(isPresented: $showPic) {
            PhotoPicker { img in insertImage(img) }
        }
        .sheet(isPresented: $showCamera) {
            CameraPicker { img in insertImage(img) }
        }
        .alert(Tr("插入链接"), isPresented: $showLinkPrompt) {
            TextField(Tr("链接文字"), text: $linkTitle)
            TextField("https://", text: $linkURL)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Button(Tr("取消"), role: .cancel) {}
            Button(Tr("插入")) { insertLink() }
                .disabled(linkURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    private func insertImage(_ img: UIImage) {
        picBusy = true
        Task {
            do {
                let url = try await API.shared.upload(image: img)
                pics.append(url)
                msg = Tr("图片已插入")
            } catch {
                msg = (error as? APIError)?.errorDescription ?? "图片上传失败"
            }
            picBusy = false
        }
    }

    private func insertChecklist() {
        let separator = bodyText.isEmpty || bodyText.hasSuffix("\n") ? "" : "\n"
        bodyText += separator + "☐ "
        focused = true
    }

    private func insertSeparator() {
        let separator = bodyText.isEmpty || bodyText.hasSuffix("\n") ? "" : "\n"
        bodyText += separator + "————————"
        focused = true
    }

    private func insertTable() {
        let separator = bodyText.isEmpty || bodyText.hasSuffix("\n") ? "" : "\n"
        bodyText += separator + "| 列 1 | 列 2 |\n|---|---|\n|   |   |"
        focused = true
    }

    private func insertBullet() {
        let separator = bodyText.isEmpty || bodyText.hasSuffix("\n") ? "" : "\n"
        bodyText += separator + "• "
        focused = true
    }

    private func insertLink() {
        let raw = linkURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else { return }
        let url = raw.contains("://") ? raw : "https://" + raw
        let label = linkTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeLabel = label.isEmpty ? raw : label
        let separator = bodyText.isEmpty || bodyText.hasSuffix("\n") ? "" : "\n"
        bodyText += separator + "[\(safeLabel)](\(url))"
        linkTitle = ""
        linkURL = ""
        focused = true
    }

    private func noteTool(_ symbol: String, _ title: String,
                          action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .medium))
                .frame(width: 40, height: 34)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(title)
    }

    private func save() async {
        let cleanTitle = titleText.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanBody = bodyText.trimmingCharacters(in: .whitespacesAndNewlines)
        var parts: [String] = []
        if !cleanTitle.isEmpty { parts.append(cleanTitle) }
        if !cleanBody.isEmpty { parts.append(cleanBody) }
        if !pics.isEmpty {
            let imgs = pics.map { "[图]" + $0 }.joined(separator: "\n")
            parts.append(imgs)
        }
        var body = parts.joined(separator: "\n")
        if bodyStyle != 0 {
            body = "[样式]\(bodyStyle)\n" + body
        }
        guard !body.isEmpty else { return }
        busy = true
        msg = ""

        let firstLine = cleanTitle.isEmpty
            ? (cleanBody.split(separator: "\n").first.map(String.init)
               ?? (pics.isEmpty ? Tr("备忘录") : Tr("图片")))
            : cleanTitle
        let title = String(firstLine.prefix(24))

        let ok: Bool
        if editingId.isEmpty {
            ok = await API.shared.addFavorite(kind: "text", content: body, title: title, from: "")
        } else {
            ok = await API.shared.updateFavorite(id: editingId, content: body, title: title)
        }
        busy = false
        if ok {
            DiagLog.shared.note("收藏：保存了一条笔记（" + String(body.count) + " 字）")
            onSaved(body, title, !editingId.isEmpty)
            dismiss()
        } else {
            msg = Tr("保存失败，再试一次")
        }
    }
}

struct FavoriteNoteDetailSheet: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    let id: String
    @State private var content: String
    let createdAt: String

    let pinned: Bool

    let onChanged: () -> Void

    @State private var editing = false
    @State private var copied = false
    @State private var isPinned = false
    @State private var showForward = false
    @State private var togglingChecklist = false

    @State private var viewerPath: String?

    init(id: String,
         content: String,
         createdAt: String = "",
         pinned: Bool = false,
         onChanged: @escaping () -> Void) {
        self.id = id
        _content = State(initialValue: content)
        self.createdAt = createdAt
        self.pinned = pinned
        self.onChanged = onChanged
    }

    private var hasPic: Bool {
        content.components(separatedBy: "\n").contains { $0.hasPrefix("[图]") }
    }

    private var lines: [String] {
        content.components(separatedBy: "\n")
    }

    private var bodyStyle: Int {
        guard let line = lines.first(where: { $0.hasPrefix("[样式]") }),
              let value = Int(line.dropFirst(4)),
              (0...2).contains(value) else { return 0 }
        return value
    }

    private var bodyFont: Font {
        switch bodyStyle {
        case 1: return .title3.weight(.semibold)
        case 2: return .body.monospaced()
        default: return .body
        }
    }

    private var titleText: String {
        lines.first(where: {
            !$0.hasPrefix("[图]")
                && !$0.hasPrefix("[样式]")
                && !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }) ?? Tr("备忘录")
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 14) {
                    Text(titleText)
                        .font(.largeTitle.bold())
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if !createdAt.isEmpty {
                        Text(TimeFmt.bill(createdAt))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }

                    let titleIndex = lines.firstIndex(where: {
                        !$0.hasPrefix("[图]")
                            && !$0.hasPrefix("[样式]")
                            && !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    })
                    ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                        if index == titleIndex { EmptyView() }
                        else if line.hasPrefix("[样式]") { EmptyView() }
                        else if line.hasPrefix("[图]") {
                            NoteImageBlock(path: String(line.dropFirst(3))) { p in viewerPath = p }
                        } else if line.hasPrefix("☐") || line.hasPrefix("☑") {
                            Button {
                                toggleChecklist(at: index)
                            } label: {
                                HStack(alignment: .top, spacing: 9) {
                                    Image(systemName: line.hasPrefix("☑")
                                          ? "checkmark.square.fill" : "square")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundStyle(line.hasPrefix("☑")
                                                         ? Color.accentColor : Color.secondary)
                                    Text(String(line.dropFirst()).trimmingCharacters(in: .whitespaces))
                                        .font(bodyFont)
                                        .foregroundStyle(C.label)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Spacer(minLength: 0)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .disabled(togglingChecklist)
                        } else if line.trimmingCharacters(in: .whitespacesAndNewlines) == "————————" {
                            Divider().padding(.vertical, 6)
                        } else if line.contains("|"),
                                  !isTableRule(line) {
                            noteTableRow(line)
                        } else if !line.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            linkedText(line)
                                .font(bodyFont)
                                .textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    if content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(Tr("（空）"))
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 36)
            }
            .background(C.pageBg)
            .navigationTitle(Tr("备忘录"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Tr("关闭")) { dismiss() }
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button { editing = true } label: {
                        Image(systemName: "square.and.pencil")
                    }
                    Menu {
                        Button {
                            UIPasteboard.general.string = content
                            copied = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { copied = false }
                        } label: {
                            Label(copied ? Tr("已复制") : Tr("复制"), systemImage: "doc.on.doc")
                        }
                        Button { Task { await pin(!isPinned) } } label: {
                            Label(isPinned ? Tr("取消置顶") : Tr("置顶"),
                                  systemImage: isPinned ? "pin.slash" : "pin")
                        }
                        Button { showForward = true } label: {
                            Label(Tr("转发给朋友"), systemImage: "arrowshape.turn.up.right")
                        }
                        Divider()
                        Button(role: .destructive) { Task { await remove() } } label: {
                            Label(Tr("删除"), systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .overlay {
            if let p = viewerPath, !p.isEmpty {
                PhotoPager(paths: [p], startIndex: 0, showActions: true) { viewerPath = nil }
            }
        }
        .task { isPinned = pinned }

        .sheet(isPresented: $showForward) {

            ForwardPickerView(items: [ForwardItem(kind: hasPic ? "note" : "text", content: content)]) { }
                .environmentObject(app)
        }
        .sheet(isPresented: $editing) {
            FavoriteNoteComposeSheet(editingId: id, initial: content) { body, _, _ in
                content = body
                onChanged()
            }
            .environmentObject(app)
        }
    }

    private func linkedText(_ raw: String) -> Text {
        if let attributed = try? AttributedString(
            markdown: raw,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            return Text(attributed)
        }
        return Text(raw)
    }

    private func tableCells(_ line: String) -> [String] {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        var body = trimmed
        if body.hasPrefix("|") { body.removeFirst() }
        if body.hasSuffix("|") { body.removeLast() }
        return body.split(separator: "|", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
    }

    private func isTableRule(_ line: String) -> Bool {
        let cells = tableCells(line)
        return !cells.isEmpty && cells.allSatisfy {
            !$0.isEmpty && $0.allSatisfy { $0 == "-" || $0 == ":" }
        }
    }

    private func noteTableRow(_ line: String) -> some View {
        let cells = tableCells(line)
        return HStack(spacing: 0) {
            ForEach(Array(cells.enumerated()), id: \.offset) { _, value in
                Text(value.isEmpty ? " " : value)
                    .font(pf(13.5))
                    .foregroundStyle(C.label)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 9)
                    .frame(minHeight: 36)
                    .overlay {
                        Rectangle()
                            .stroke(C.hairline.opacity(0.8), lineWidth: 0.5)
                    }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func toggleChecklist(at index: Int) {
        var next = lines
        guard next.indices.contains(index) else { return }
        let line = next[index]
        guard line.hasPrefix("☐") || line.hasPrefix("☑") else { return }
        let mark = line.hasPrefix("☐") ? "☑" : "☐"
        next[index] = mark + String(line.dropFirst())
        let previous = content
        content = next.joined(separator: "\n")
        togglingChecklist = true
        Task {
            let ok = await API.shared.updateFavorite(
                id: id,
                content: content,
                title: titleText
            )
            if ok {
                onChanged()
            } else {
                content = previous
                app.show(Tr("清单状态保存失败"))
            }
            togglingChecklist = false
        }
    }

    private func pin(_ on: Bool) async {
        if await API.shared.updateFavorite(id: id, pinned: on) {
            isPinned = on
            DiagLog.shared.note(on ? "收藏：置顶了一条" : "收藏：取消置顶")
            onChanged()
        }
    }

    private func remove() async {
        if let error = await API.shared.deleteFavorite(id) {
            app.show(error)
            return
        }
        DiagLog.shared.note("收藏：删掉了一条笔记")
        onChanged()
        dismiss()
    }
}
