import SwiftUI
import UIKit

private enum NoteToolAction {
    case checklist
    case table(rows: Int, cols: Int)
    case customTable
    case camera
    case photo
    case bullet
    case format(Int)
    case markup
    case link
    case separator
}

private final class NativeNoteToolbarCoordinator: NSObject {
    var onAction: (NoteToolAction) -> Void

    init(onAction: @escaping (NoteToolAction) -> Void) {
        self.onAction = onAction
    }

    func fire(_ action: NoteToolAction) {
        SystemHaptics.selection()
        onAction(action)
    }
}

private struct NativeNoteToolbar: UIViewRepresentable {
    let onAction: (NoteToolAction) -> Void

    func makeCoordinator() -> NativeNoteToolbarCoordinator {
        NativeNoteToolbarCoordinator(onAction: onAction)
    }

    func makeUIView(context: Context) -> UIToolbar {
        let toolbar = UIToolbar(frame: CGRect(x: 0, y: 0,
                                              width: 320, height: 50))
        toolbar.barStyle = .default
        toolbar.isTranslucent = true
        toolbar.clipsToBounds = true
        toolbar.tintColor = UIColor(C.green)
        toolbar.items = makeItems(context.coordinator)
        return toolbar
    }

    func updateUIView(_ toolbar: UIToolbar, context: Context) {
        context.coordinator.onAction = onAction
    }

    private func makeItems(_ coordinator: NativeNoteToolbarCoordinator)
        -> [UIBarButtonItem] {
        func action(_ title: String,
                    _ symbol: String,
                    _ tool: NoteToolAction) -> UIAction {
            UIAction(title: title, image: UIImage(systemName: symbol)) {
                [weak coordinator] _ in
                coordinator?.fire(tool)
            }
        }

        let checklist = UIBarButtonItem(
            title: nil,
            image: UIImage(systemName: "checklist"),
            primaryAction: action(Tr("清单"), "checklist", .checklist),
            menu: nil
        )
        checklist.accessibilityLabel = Tr("插入清单")

        let tableSizes = (2...5).map { size in
            action("\(size) × \(size)", "tablecells",
                   .table(rows: size, cols: size))
        }
        let tableMenu = UIMenu(
            title: Tr("插入表格"),
            children: tableSizes + [
                action(Tr("更多尺寸…"), "tablecells.badge.ellipsis",
                       .customTable)
            ]
        )
        let table = UIBarButtonItem(
            title: nil,
            image: UIImage(systemName: "tablecells"),
            primaryAction: nil,
            menu: tableMenu
        )
        table.accessibilityLabel = Tr("插入表格")

        let attachmentMenu = UIMenu(
            title: Tr("添加附件"),
            children: [
                action(Tr("照片"), "photo", .photo),
                action(Tr("相机"), "camera", .camera)
            ]
        )
        let attachment = UIBarButtonItem(
            title: nil,
            image: UIImage(systemName: "paperclip"),
            primaryAction: nil,
            menu: attachmentMenu
        )
        attachment.accessibilityLabel = Tr("添加附件")

        let formatMenu = UIMenu(
            title: Tr("文字格式"),
            children: [
                action(Tr("正文"), "text.alignleft", .format(0)),
                action(Tr("标题"), "textformat.size.larger", .format(1)),
                action(Tr("等宽"), "textformat.123", .format(2))
            ]
        )
        let format = UIBarButtonItem(
            title: nil,
            image: UIImage(systemName: "textformat"),
            primaryAction: nil,
            menu: formatMenu
        )
        format.accessibilityLabel = Tr("文字格式")

        let markup = UIBarButtonItem(
            title: nil,
            image: UIImage(systemName: "paintbrush.pointed.fill"),
            primaryAction: action(Tr("标记"), "paintbrush.pointed.fill", .markup),
            menu: nil
        )
        markup.accessibilityLabel = Tr("标记")

        let moreMenu = UIMenu(
            title: Tr("插入"),
            children: [
                action(Tr("项目符号"), "list.bullet", .bullet),
                action(Tr("链接"), "link", .link),
                action(Tr("分隔线"), "minus", .separator)
            ]
        )
        let more = UIBarButtonItem(
            title: nil,
            image: UIImage(systemName: "ellipsis.circle"),
            primaryAction: nil,
            menu: moreMenu
        )
        more.accessibilityLabel = Tr("更多插入")

        let spaces = (0..<5).map { _ in
            UIBarButtonItem(barButtonSystemItem: .flexibleSpace,
                            target: nil, action: nil)
        }
        return [
            checklist, spaces[0], table, spaces[1],
            attachment, spaces[2], markup, spaces[3],
            format, spaces[4], more
        ]
    }
}

private struct NoteTableDraft: Identifiable, Equatable {
    let id: UUID
    var rows: Int
    var cols: Int
    var cells: [[String]]

    init(rows: Int, cols: Int) {
        let safeRows = min(8, max(2, rows))
        let safeCols = min(8, max(2, cols))
        self.id = UUID()
        self.rows = safeRows
        self.cols = safeCols
        self.cells = (0..<safeRows).map { row in
            (0..<safeCols).map { col in
                row == 0 ? Tr("列") + " \(col + 1)" : ""
            }
        }
    }

    init(id: UUID = UUID(),
         rows: Int,
         cols: Int,
         cells: [[String]]) {
        let safeRows = min(8, max(2, rows))
        let safeCols = min(8, max(2, cols))
        let normalized: [[String]] = (0..<safeRows).map { row in
            (0..<safeCols).map { col in
                guard cells.indices.contains(row),
                      cells[row].indices.contains(col) else { return "" }
                return cells[row][col]
            }
        }
        self.id = id
        self.rows = safeRows
        self.cols = safeCols
        self.cells = normalized
    }
}

private enum NoteDisplayBlock: Identifiable {
    case line(index: Int, text: String)
    case table(slot: Int, value: NoteTableDraft)

    var id: String {
        switch self {
        case .line(let index, _): return "line:\(index)"
        case .table(let slot, _): return "table:\(slot)"
        }
    }
}

private enum NoteTableCodec {
    static func split(_ content: String)
        -> (lines: [String], tables: [NoteTableDraft]) {
        let raw = content.components(separatedBy: "\n")
        var lines: [String] = []
        var tables: [NoteTableDraft] = []
        var index = 0
        while index < raw.count {
            if let size = tableSize(raw[index]),
               index + size.rows + 1 < raw.count,
               raw[index + size.rows + 1] == "[/表格]" {
                var cells = Array(
                    repeating: Array(repeating: "", count: size.cols),
                    count: size.rows
                )
                for row in 0..<size.rows {
                    let values = raw[index + row + 1]
                        .components(separatedBy: "\t")
                    for col in 0..<size.cols where col < values.count {
                        cells[row][col] = values[col]
                    }
                }
                tables.append(NoteTableDraft(rows: size.rows,
                                             cols: size.cols,
                                             cells: cells))
                index += size.rows + 2
                continue
            }
            lines.append(raw[index])
            index += 1
        }
        return (lines, tables)
    }

    static func displayBlocks(from content: String) -> [NoteDisplayBlock] {
        let raw = content.components(separatedBy: "\n")
        var blocks: [NoteDisplayBlock] = []
        var slot = 0
        var index = 0
        while index < raw.count {
            if let size = tableSize(raw[index]),
               index + size.rows + 1 < raw.count,
               raw[index + size.rows + 1] == "[/表格]" {
                var cells = Array(
                    repeating: Array(repeating: "", count: size.cols),
                    count: size.rows
                )
                for row in 0..<size.rows {
                    let values = raw[index + row + 1]
                        .components(separatedBy: "\t")
                    for col in 0..<size.cols where col < values.count {
                        cells[row][col] = values[col]
                    }
                }
                blocks.append(.table(
                    slot: slot,
                    value: NoteTableDraft(rows: size.rows,
                                          cols: size.cols,
                                          cells: cells)
                ))
                slot += 1
                index += size.rows + 2
                continue
            }
            blocks.append(.line(index: index, text: raw[index]))
            index += 1
        }
        return blocks
    }

    static func appending(_ tables: [NoteTableDraft],
                          to body: String) -> String {
        let blocks = tables.map { table in
            var rows = ["[表格]\(table.rows)x\(table.cols)"]
            for row in 0..<table.rows {
                rows.append((0..<table.cols).map { col in
                    let value = table.cells.indices.contains(row)
                        && table.cells[row].indices.contains(col)
                        ? table.cells[row][col] : ""
                    return value
                        .replacingOccurrences(of: "\t", with: " ")
                        .replacingOccurrences(of: "\n", with: " ")
                }.joined(separator: "\t"))
            }
            rows.append("[/表格]")
            return rows.joined(separator: "\n")
        }
        guard !blocks.isEmpty else { return body }
        let clean = body.trimmingCharacters(in: .whitespacesAndNewlines)
        return (clean.isEmpty ? "" : clean + "\n\n")
            + blocks.joined(separator: "\n\n")
    }

    private static func tableSize(_ line: String) -> (rows: Int, cols: Int)? {
        guard line.hasPrefix("[表格]") else { return nil }
        let spec = line.dropFirst(4).lowercased()
        let parts = spec.split(separator: "x")
        guard parts.count == 2,
              let rows = Int(parts[0]),
              let cols = Int(parts[1]),
              (2...8).contains(rows),
              (2...8).contains(cols) else { return nil }
        return (rows, cols)
    }
}

private struct NoteNativeTableGrid: View {
    @Binding var table: NoteTableDraft
    var editable = true
    var onDelete: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Label("\(table.rows) × \(table.cols)",
                      systemImage: "tablecells")
                    .font(pf(12.5, .semibold))
                    .foregroundStyle(C.label)
                Spacer(minLength: 8)
                if let onDelete {
                    Button(role: .destructive, action: onDelete) {
                        Image(systemName: "trash")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(C.red)
                            .frame(width: 30, height: 30)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Tr("删除表格"))
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 36)

            Divider()

            ScrollView(.horizontal, showsIndicators: false) {
                Grid(horizontalSpacing: 0, verticalSpacing: 0) {
                    ForEach(0..<table.rows, id: \.self) { row in
                        GridRow {
                            ForEach(0..<table.cols, id: \.self) { col in
                                tableCell(row: row, col: col)
                            }
                        }
                    }
                }
                .frame(minWidth: CGFloat(table.cols) * 68)
            }
        }
        .background(C.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(C.hairline, lineWidth: 0.7)
        }
    }

    @ViewBuilder
    private func tableCell(row: Int, col: Int) -> some View {
        let background = row == 0
            ? C.controlSurface
            : Color.clear
        Group {
            if editable {
                TextField("", text: cellBinding(row, col))
                    .textFieldStyle(.plain)
                    .font(pf(13.5, row == 0 ? .semibold : .regular))
            } else {
                Text(cellValue(row, col).isEmpty
                     ? " " : cellValue(row, col))
                    .font(pf(13.5, row == 0 ? .semibold : .regular))
                    .foregroundStyle(C.label)
                    .textSelection(.enabled)
            }
        }
        .padding(.horizontal, 8)
        .frame(width: 68, alignment: .leading)
        .frame(minHeight: 38, alignment: .leading)
        .background(background)
        .overlay {
            Rectangle()
                .stroke(C.hairline.opacity(0.72), lineWidth: 0.5)
        }
    }

    private func cellValue(_ row: Int, _ col: Int) -> String {
        guard table.cells.indices.contains(row),
              table.cells[row].indices.contains(col) else { return "" }
        return table.cells[row][col]
    }

    private func cellBinding(_ row: Int, _ col: Int) -> Binding<String> {
        Binding(
            get: { cellValue(row, col) },
            set: { value in
                guard table.cells.indices.contains(row),
                      table.cells[row].indices.contains(col) else { return }
                table.cells[row][col] = value
            }
        )
    }
}

private struct NoteTableSizeSheet: View {
    let onInsert: (Int, Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var rows = 2
    @State private var cols = 2

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                HStack(spacing: 12) {
                    sizeStepper(Tr("行"), value: $rows)
                    sizeStepper(Tr("列"), value: $cols)
                }
                NoteNativeTableGrid(
                    table: .constant(NoteTableDraft(rows: rows,
                                                    cols: cols)),
                    editable: false
                )
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .background(C.pageBg)
            .navigationTitle(Tr("插入表格"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Tr("取消")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(Tr("插入")) {
                        onInsert(rows, cols)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    private func sizeStepper(_ title: String,
                             value: Binding<Int>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Stepper(value: value, in: 2...8) {
                Text("\(value.wrappedValue)")
                    .font(pf(16, .semibold))
                    .monospacedDigit()
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(C.cardBg,
                    in: RoundedRectangle(cornerRadius: 14,
                                         style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(C.hairline, lineWidth: 0.7)
        }
    }
}

struct FavoriteNoteComposeSheet: View {
    typealias SaveHandler = (String, String, Bool) -> Void

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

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
    @State private var showMarkup = false
    @State private var picBusy = false
    @State private var pics: [String] = []
    @State private var stagedLocalImages: Set<String> = []
    @State private var pendingImageUploads:
        [String: Task<String?, Never>] = [:]
    @State private var didCommitDraft = false
    @State private var bodyStyle = 0
    @State private var showLinkPrompt = false
    @State private var linkTitle = ""
    @State private var linkURL = ""
    @State private var tables: [NoteTableDraft] = []
    @State private var showTableSize = false

    init(editingId: String = "", initial: String = "", onSaved: @escaping SaveHandler) {
        self.editingId = editingId
        self.initial = initial
        self.onSaved = onSaved

        let split = NoteTableCodec.split(initial)
        var body: [String] = []
        var imgs: [String] = []
        var style = 0
        for line in split.lines {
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
        _tables = State(initialValue: split.tables)
    }

    private var canSave: Bool {
        !titleText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !bodyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !pics.isEmpty
            || !tables.isEmpty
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

                if !tables.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: 12) {
                            ForEach(Array(tables.indices), id: \.self) { index in
                                NoteNativeTableGrid(
                                    table: $tables[index],
                                    editable: true,
                                    onDelete: {
                                        tables.remove(at: index)
                                        msg = Tr("表格已移除")
                                    }
                                )
                                .frame(width: min(320, max(238, L.width - 58)))
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                    }
                }

                if !pics.isEmpty {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 8)], spacing: 8) {
                        ForEach(pics, id: \.self) { p in
                            ZStack(alignment: .topTrailing) {
                                RemoteImage(path: p, mode: .fill, maxSide: 600)
                                    .frame(height: 88)
                                    .frame(maxWidth: .infinity)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                Button { removeImage(p) } label: {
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
                    .disabled(busy || picBusy || !canSave)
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
                            .padding(.vertical, 6)
                            .background(C.navBg)
                    }

                    NativeNoteToolbar { action in
                        switch action {
                        case .checklist:
                            insertChecklist()
                        case .table(let rows, let cols):
                            insertTable(rows: rows, cols: cols)
                        case .customTable:
                            showTableSize = true
                        case .camera:
                            if !picBusy { showCamera = true }
                        case .photo:
                            if !picBusy { showPic = true }
                        case .bullet:
                            insertBullet()
                        case .format(let value):
                            bodyStyle = value
                        case .markup:
                            focused = false
                            showMarkup = true
                        case .link:
                            linkTitle = ""
                            linkURL = ""
                            showLinkPrompt = true
                        case .separator:
                            insertSeparator()
                        }
                    }
                    .frame(height: 50)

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
                    .background(C.navBg)
                }
            }
        }
        .sheet(isPresented: $showTableSize) {
            NoteTableSizeSheet { rows, cols in
                insertTable(rows: rows, cols: cols)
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
        .fullScreenCover(isPresented: $showMarkup) {
            MessageHandwritingPadView(
                dark: colorScheme == .dark,
                mode: .doodle,
                title: Tr("备忘录标记"),
                subtitle: Tr("画笔"),
                sendTitle: Tr("完成"),
                onCancel: {
                    showMarkup = false
                },
                onSend: { image in
                    showMarkup = false
                    insertImage(image)
                }
            )
        }
        .onDisappear {
            discardUncommittedPhotos()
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
        guard !picBusy else { return }
        picBusy = true
        msg = Tr("正在保存照片…")
        Task {
            guard let stored = await LocalStore.stageNoteImage(img) else {
                picBusy = false
                msg = Tr("照片保存失败，请重试")
                return
            }
            pics.append(stored.name)
            stagedLocalImages.insert(stored.name)
            picBusy = false
            msg = Tr("照片已保存到本机，正在同步")

            let upload = Task<String?, Never> {
                try? await API.shared.uploadNoteJPEG(stored.data)
            }
            pendingImageUploads[stored.name] = upload
            let remote = await upload.value
            finishImageUpload(local: stored.name, remote: remote)
        }
    }

    private func applyUploadedImage(local: String, remote: String) {
        guard pics.contains(local) else {
            LocalStore.discardStagedNoteImage(local)
            stagedLocalImages.remove(local)
            return
        }
        let stable = ImageCacheKey.stablePath(remote)
        let preview = ImageStore.shared.get(local)
        _ = LocalStore.promoteNoteImage(
            localName: local,
            remotePath: stable
        )
        if let preview {
            ImageStore.shared.put(stable, preview)
            ImageStore.shared.put(remote, preview)
        }
        if let index = pics.firstIndex(of: local) {
            pics[index] = remote
        }
        stagedLocalImages.remove(local)
        msg = Tr("照片已保存并同步")
    }

    private func finishImageUpload(local: String, remote: String?) {
        pendingImageUploads.removeValue(forKey: local)
        guard let remote, !remote.isEmpty else {
            if pics.contains(local) {
                msg = Tr("照片已保存在本机，联网后可继续同步")
            }
            return
        }
        applyUploadedImage(local: local, remote: remote)
    }

    private func removeImage(_ path: String) {
        pics.removeAll { $0 == path }
        pendingImageUploads.removeValue(forKey: path)?.cancel()
        if stagedLocalImages.remove(path) != nil {
            LocalStore.discardStagedNoteImage(path)
        }
    }

    private func settlePendingPhotos() async {
        guard !app.offline, !pendingImageUploads.isEmpty else { return }
        let pending = Array(pendingImageUploads)
        for (local, task) in pending {
            if let remote = await task.value, !remote.isEmpty {
                applyUploadedImage(local: local, remote: remote)
            }
        }
    }

    private func discardUncommittedPhotos() {
        guard !didCommitDraft else { return }
        for task in pendingImageUploads.values {
            task.cancel()
        }
        for path in stagedLocalImages {
            LocalStore.discardStagedNoteImage(path)
        }
        pendingImageUploads.removeAll()
        stagedLocalImages.removeAll()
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

    private func insertTable(rows: Int, cols: Int) {
        tables.append(NoteTableDraft(rows: rows, cols: cols))
        focused = false
        msg = Tr("表格已插入，可直接点单元格编辑")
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

    private func save() async {
        guard !busy else { return }
        busy = true
        msg = ""
        await settlePendingPhotos()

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
        body = NoteTableCodec.appending(tables, to: body)
        if bodyStyle != 0 {
            body = "[样式]\(bodyStyle)\n" + body
        }
        guard !body.isEmpty else {
            busy = false
            return
        }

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
            didCommitDraft = true
            pendingImageUploads.removeAll()
            stagedLocalImages.removeAll()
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

    private var blocks: [NoteDisplayBlock] {
        NoteTableCodec.displayBlocks(from: content)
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

    private var titleLineIndex: Int? {
        blocks.compactMap { block -> Int? in
            guard case .line(let index, let line) = block,
                  !line.hasPrefix("[图]"),
                  !line.hasPrefix("[样式]"),
                  !line.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            else { return nil }
            return index
        }.first
    }

    private var titleText: String {
        guard let index = titleLineIndex, lines.indices.contains(index) else {
            return Tr("备忘录")
        }
        return lines[index]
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

                    ForEach(blocks) { block in
                        switch block {
                        case .table(_, let table):
                            NoteNativeTableGrid(
                                table: .constant(table),
                                editable: false
                            )
                        case .line(let index, let line):
                            if index == titleLineIndex { EmptyView() }
                            else if line.hasPrefix("[样式]") { EmptyView() }
                            else if line.hasPrefix("[图]") {
                                NoteImageBlock(path: String(line.dropFirst(3))) { p in
                                    viewerPath = p
                                }
                            } else if line.hasPrefix("☐") || line.hasPrefix("☑") {
                                Button {
                                    toggleChecklist(at: index)
                                } label: {
                                    HStack(alignment: .top, spacing: 9) {
                                        Image(systemName: line.hasPrefix("☑")
                                              ? "checkmark.square.fill" : "square")
                                            .font(.system(size: 18, weight: .medium))
                                            .foregroundStyle(line.hasPrefix("☑")
                                                             ? Color.accentColor
                                                             : Color.secondary)
                                        Text(String(line.dropFirst())
                                            .trimmingCharacters(in: .whitespaces))
                                            .font(bodyFont)
                                            .foregroundStyle(C.label)
                                            .fixedSize(horizontal: false,
                                                       vertical: true)
                                        Spacer(minLength: 0)
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .disabled(togglingChecklist)
                            } else if line.trimmingCharacters(
                                in: .whitespacesAndNewlines
                            ) == "————————" {
                                Divider().padding(.vertical, 6)
                            } else if line.contains("|"),
                                      !isTableRule(line) {
                                noteTableRow(line)
                            } else if !line.trimmingCharacters(
                                in: .whitespacesAndNewlines
                            ).isEmpty {
                                linkedText(line)
                                    .font(bodyFont)
                                    .textSelection(.enabled)
                                    .fixedSize(horizontal: false,
                                               vertical: true)
                                    .frame(maxWidth: .infinity,
                                           alignment: .leading)
                            }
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
