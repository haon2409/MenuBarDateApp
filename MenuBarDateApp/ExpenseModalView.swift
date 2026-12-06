import SwiftUI
import AppKit

struct ExpenseModalView: View {
    @ObservedObject var viewModel: CalendarPopupViewModel
    @ObservedObject private var typeConfig = ExpenseTypeConfig.shared
    @ObservedObject private var tagStore = ExpenseTagStore.shared
    
    @State private var inputAmount: String = ""
    @State private var inputNote: String = ""
    @State private var inputType: ExpenseType = ExpenseTypeConfig.shared.defaultType
    @State private var showError: Bool = false
    
    // Edit state
    @State private var editingId: String? = nil
    @State private var editAmount: String = ""
    @State private var editNote: String = ""
    @State private var editType: ExpenseType = ExpenseTypeConfig.shared.defaultType
    
    private var dateTitle: String {
        let parts = viewModel.expenseDateStr.split(separator: "-")
        guard parts.count == 3 else { return viewModel.expenseDateStr }
        return "\(parts[2])/\(parts[1])"
    }
    
    private var isInputValid: Bool {
        let cleaned = inputAmount
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespaces)
        guard let amount = Int(cleaned), amount > 0 else { return false }
        return true
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header + nút X
            HStack {
                Text("Chi tiêu trong ngày \(dateTitle)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                
                Spacer()
                
                Button {
                    viewModel.closeExpenseModal()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                        .padding(4)
                        .background(Color(hex: "#4a4d53"))
                        .clipShape(Circle())
                }
                .buttonStyle(PlainButtonStyle())
            }
            
            // Tổng
            HStack {
                Text("Tổng:")
                    .font(.system(size: 12))
                    .foregroundColor(Color(hex: "#a0a0a0"))
                Text(viewModel.formatAmount(viewModel.expenseDayTotal))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color(hex: "#fbbc04"))
            }
            .padding(.vertical, 4)
            
            Divider().background(Color(hex: "#4a4d53"))
            
            // Danh sách chi tiêu
            ScrollView {
                VStack(spacing: 6) {
                    ForEach(viewModel.expensesForSelectedDay) { exp in
                        if editingId == exp.id {
                            // --- Chế độ Edit ---
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 6) {
                                    TextField("Số tiền", text: $editAmount)
                                        .textFieldStyle(PlainTextFieldStyle())
                                        .padding(6)
                                        .background(Color(hex: "#202124"))
                                        .foregroundColor(.white)
                                        .cornerRadius(4)
                                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color(hex: "#1bb5d6"), lineWidth: 1))
                                        .frame(width: 100)
                                        .onChange(of: editAmount) { _, newValue in
                                            editAmount = formatWhileTyping(newValue)
                                        }
                                    
                                    NoteTagField(
                                        text: $editNote,
                                        type: editType,
                                        placeholder: "Ghi chú",
                                        isHighlighted: true
                                    )
                                }
                                
                                HStack(spacing: 6) {
                                    Picker("", selection: $editType) {
                                        ForEach(typeConfig.orderedTypes) { t in
                                            Text(t.displayName).tag(t)
                                        }
                                    }
                                    .pickerStyle(.menu)
                                    .labelsHidden()
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    
                                    Button {
                                        saveEdit(exp)
                                    } label: {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 14))
                                            .foregroundColor(Color(hex: "#1bb5d6"))
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                    
                                    Button {
                                        editingId = nil
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.system(size: 14))
                                            .foregroundColor(Color(hex: "#70757a"))
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(Color(hex: "#25282d"))
                            .cornerRadius(4)
                        } else {
                            // --- Chế độ hiển thị ---
                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(viewModel.formatAmount(exp.amount))
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(.white)
                                        
                                        Text(exp.type.displayName)
                                            .font(.system(size: 9, weight: .medium))
                                            .foregroundColor(exp.type.color)
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 2)
                                            .background(exp.type.color.opacity(0.15))
                                            .cornerRadius(3)
                                            .lineLimit(1)
                                    }
                                    
                                    if let note = exp.note, !note.isEmpty {
                                        Text(note)
                                            .font(.system(size: 10))
                                            .foregroundColor(Color(hex: "#a0a0a0"))
                                            .lineLimit(1)
                                    }
                                }
                                
                                Spacer()
                                
                                Button {
                                    startEdit(exp)
                                } label: {
                                    Image(systemName: "pencil.circle.fill")
                                        .font(.system(size: 14))
                                        .foregroundColor(Color(hex: "#1bb5d6"))
                                }
                                .buttonStyle(PlainButtonStyle())
                                
                                Button {
                                    viewModel.removeExpense(exp)
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .font(.system(size: 14))
                                        .foregroundColor(Color(hex: "#ff4d4d"))
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(Color(hex: "#202124"))
                            .cornerRadius(4)
                        }
                    }
                }
            }
            .frame(maxHeight: 180)
            
            // Input hàng cuối (thêm mới)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    TextField("Số tiền", text: $inputAmount)
                        .textFieldStyle(PlainTextFieldStyle())
                        .padding(7)
                        .background(Color(hex: "#202124"))
                        .foregroundColor(.white)
                        .cornerRadius(4)
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(showError ? Color.red : Color(hex: "#4a4d53"), lineWidth: 1))
                        .frame(width: 110)
                        .onChange(of: inputAmount) { _, newValue in
                            inputAmount = formatWhileTyping(newValue)
                            showError = false
                        }
                    
                    NoteTagField(
                        text: $inputNote,
                        type: inputType,
                        placeholder: "Ghi chú (tuỳ chọn)",
                        isHighlighted: false
                    )
                }
                
                HStack(spacing: 6) {
                    Picker("Loại", selection: $inputType) {
                        ForEach(typeConfig.orderedTypes) { t in
                            Text(t.displayName).tag(t)
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    
                    Button {
                        addExpense()
                    } label: {
                        Text("Thêm")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(isInputValid ? .white : Color(hex: "#70757a"))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(isInputValid ? Color(hex: "#1bb5d6") : Color(hex: "#3a3d42"))
                            .cornerRadius(5)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .disabled(!isInputValid)
                }
                
                if showError {
                    Text("Chỉ được nhập số nguyên hợp lệ")
                        .font(.system(size: 10))
                        .foregroundColor(.red)
                }
            }
        }
        .padding(16)
        .frame(width: 360)
        .background(Color(hex: "#2c2f34"))
        .cornerRadius(8)
        .shadow(color: Color.black.opacity(0.5), radius: 15, x: 0, y: 4)
    }
    
    // MARK: - Format số có dấu phẩy khi đang gõ
    private func formatWhileTyping(_ text: String) -> String {
        let digits = text.filter { $0.isNumber }
        guard !digits.isEmpty else { return "" }
        
        let limited = String(digits.prefix(12))
        guard let number = Int(limited) else { return limited }
        
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = ","
        formatter.locale = Locale(identifier: "en_US")
        return formatter.string(from: NSNumber(value: number)) ?? limited
    }
    
    private func addExpense() {
        let cleaned = inputAmount
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespaces)
        
        guard let amount = Int(cleaned), amount > 0 else {
            showError = true
            return
        }
        
        showError = false
        viewModel.addExpense(
            amount: amount,
            note: inputNote.trimmingCharacters(in: .whitespacesAndNewlines),
            type: inputType
        )
        inputAmount = ""
        inputNote = ""
        inputType = typeConfig.defaultType
    }
    
    private func startEdit(_ exp: ExpenseItem) {
        editingId = exp.id
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = ","
        editAmount = formatter.string(from: NSNumber(value: exp.amount)) ?? "\(exp.amount)"
        editNote = exp.note ?? ""
        editType = exp.type
    }
    
    private func saveEdit(_ exp: ExpenseItem) {
        let cleaned = editAmount
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespaces)
        
        guard let amount = Int(cleaned), amount > 0 else { return }
        
        viewModel.updateExpense(
            exp,
            newAmount: amount,
            newNote: editNote.trimmingCharacters(in: .whitespacesAndNewlines),
            newType: editType
        )
        editingId = nil
    }
}

// MARK: - Note Tag Autocomplete Field

/// NSTextField wrapper để lấy selection/caret thực tế từ field trên macOS.
/// SwiftUI TextField chỉ cung cấp Binding<String>, không cung cấp vị trí con trỏ.
private struct SingleLineTagTextField: NSViewRepresentable {
    @Binding var text: String
    @Binding var selection: NSRange
    @Binding var isFocused: Bool
    let placeholder: String

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text, selection: $selection, isFocused: $isFocused)
    }

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField(string: text)
        field.delegate = context.coordinator
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.textColor = .white
        field.font = .systemFont(ofSize: 12)
        field.placeholderString = placeholder
        field.cell?.wraps = false
        field.cell?.isScrollable = true
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        context.coordinator.text = $text
        context.coordinator.selection = $selection
        context.coordinator.isFocused = $isFocused
        field.placeholderString = placeholder

        // Không gán lại stringValue khi nội dung giống nhau: tránh làm nhảy caret
        // mỗi lần SwiftUI cập nhật danh sách gợi ý hoặc selection.
        if field.stringValue != text {
            field.stringValue = text
            let location = min(max(selection.location, 0), (text as NSString).length)
            let targetRange = NSRange(location: location, length: 0)
            if let editor = field.currentEditor() as? NSTextView {
                editor.setSelectedRange(targetRange)
            } else if isFocused {
                // Chọn gợi ý thường làm field kết thúc editing trước khi cập nhật text.
                // Giữ caret cần khôi phục cho lần bắt đầu editing kế tiếp.
                context.coordinator.pendingSelection = targetRange
            }
        }

        if isFocused, let window = field.window, window.firstResponder !== field.currentEditor() {
            window.makeFirstResponder(field)
        }
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var text: Binding<String>
        var selection: Binding<NSRange>
        var isFocused: Binding<Bool>
        var pendingSelection: NSRange?
        private var selectionObserver: NSObjectProtocol?

        init(text: Binding<String>, selection: Binding<NSRange>, isFocused: Binding<Bool>) {
            self.text = text
            self.selection = selection
            self.isFocused = isFocused
        }

        func controlTextDidBeginEditing(_ notification: Notification) {
            isFocused.wrappedValue = true
            if let field = notification.object as? NSTextField,
               let editor = field.currentEditor() as? NSTextView {
                if let pending = pendingSelection {
                    let location = min(max(pending.location, 0), (field.stringValue as NSString).length)
                    editor.setSelectedRange(NSRange(location: location, length: 0))
                    pendingSelection = nil
                }
                updateSelection(from: editor)

                if let selectionObserver {
                    NotificationCenter.default.removeObserver(selectionObserver)
                }
                selectionObserver = NotificationCenter.default.addObserver(
                    forName: NSTextView.didChangeSelectionNotification,
                    object: editor,
                    queue: .main
                ) { [weak self] notification in
                    guard let editor = notification.object as? NSTextView else { return }
                    self?.updateSelection(from: editor)
                }
            }
        }

        func controlTextDidEndEditing(_ notification: Notification) {
            if let selectionObserver {
                NotificationCenter.default.removeObserver(selectionObserver)
                self.selectionObserver = nil
            }
            isFocused.wrappedValue = false
        }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            text.wrappedValue = field.stringValue
            if let editor = field.currentEditor() as? NSTextView {
                updateSelection(from: editor)
            }
        }

        func updateSelection(from editor: NSTextView) {
            let newSelection = editor.selectedRange()
            if selection.wrappedValue != newSelection {
                selection.wrappedValue = newSelection
            }
        }

        deinit {
            if let selectionObserver {
                NotificationCenter.default.removeObserver(selectionObserver)
            }
        }
    }
}

struct NoteTagField: View {
    @Binding var text: String
    let type: ExpenseType
    var placeholder: String = "Ghi chú"
    var isHighlighted: Bool = false

    @ObservedObject private var tagStore = ExpenseTagStore.shared
    @State private var showSuggestions = false
    @State private var selection = NSRange(location: 0, length: 0)
    @State private var isFocused = false
    @State private var isHoveringSuggestions = false
    @State private var isApplyingSuggestion = false

    private var suggestions: [String] {
        tagStore.suggestions(for: text, selection: selection, type: type)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SingleLineTagTextField(
                text: $text,
                selection: $selection,
                isFocused: $isFocused,
                placeholder: placeholder
            )
            .padding(isHighlighted ? 6 : 7)
            .frame(minHeight: 16)
            .background(Color(hex: "#202124"))
            .foregroundColor(.white)
            .cornerRadius(4)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(isHighlighted ? Color(hex: "#1bb5d6") : Color(hex: "#4a4d53"), lineWidth: 1)
            )
            .onChange(of: text) { _, _ in
                guard !isApplyingSuggestion else { return }
                showSuggestions = isFocused && !suggestions.isEmpty
            }
            .onChange(of: selection) { _, _ in
                guard !isApplyingSuggestion else { return }
                showSuggestions = isFocused && !suggestions.isEmpty
            }
            .onChange(of: isFocused) { _, focused in
                guard !isApplyingSuggestion else { return }
                if focused {
                    showSuggestions = !suggestions.isEmpty
                } else if !isHoveringSuggestions {
                    showSuggestions = false
                }
            }
            .onChange(of: type) { _, _ in
                showSuggestions = isFocused && !tagStore.suggestions(for: text, selection: selection, type: type).isEmpty
            }

            if showSuggestions && !suggestions.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(suggestions, id: \.self) { tag in
                        Button {
                            isApplyingSuggestion = true
                            let replacement = replacingCurrentToken(with: tag)
                            text = replacement.text
                            selection = NSRange(location: replacement.caret, length: 0)
                            showSuggestions = false
                            isFocused = true
                            DispatchQueue.main.async {
                                isFocused = true
                                isApplyingSuggestion = false
                            }
                        } label: {
                            HStack {
                                Text(tag)
                                    .font(.system(size: 11))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                                Spacer()
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PlainButtonStyle())
                        .background(Color(hex: "#25282d"))

                        if tag != suggestions.last {
                            Divider().background(Color(hex: "#3b3e43"))
                        }
                    }
                }
                .background(Color(hex: "#25282d"))
                .cornerRadius(4)
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(Color(hex: "#4a4d53"), lineWidth: 1)
                )
                .padding(.top, 2)
                .onHover { hovering in
                    isHoveringSuggestions = hovering
                    if !hovering && !isFocused {
                        showSuggestions = false
                    }
                }
            }
        }
    }

    /// Thay đúng tag chứa con trỏ; giữ nguyên các tag và dấu phân cách còn lại.
    private func replacingCurrentToken(with tag: String) -> (text: String, caret: Int) {
        let nsText = text as NSString
        let range = ExpenseTagStore.tokenRange(in: text, selection: selection)
        let updated = nsText.replacingCharacters(in: range, with: tag)
        return (updated, range.location + (tag as NSString).length)
    }
}
