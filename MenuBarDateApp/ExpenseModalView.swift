import SwiftUI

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
                                        TagChipsView(tags: ExpenseTagStore.splitTags(note), compact: true)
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

// MARK: - Tag Chip Views

/// Chip hiển thị một tag với màu ổn định theo tên.
struct TagChipView: View {
    let tag: String
    var showRemove: Bool = false
    var compact: Bool = false
    var onRemove: (() -> Void)? = nil
    
    private var color: Color { TagColor.color(for: tag) }
    
    var body: some View {
        HStack(spacing: compact ? 2 : 4) {
            Text(tag)
                .font(.system(size: compact ? 9 : 11, weight: .medium))
                .foregroundColor(.white)
                .lineLimit(1)
            
            if showRemove {
                Button {
                    onRemove?()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: compact ? 7 : 8, weight: .bold))
                        .foregroundColor(.white.opacity(0.85))
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.horizontal, compact ? 5 : 7)
        .padding(.vertical, compact ? 2 : 3)
        .background(color.opacity(0.28))
        .overlay(
            RoundedRectangle(cornerRadius: compact ? 4 : 6)
                .stroke(color.opacity(0.55), lineWidth: 1)
        )
        .cornerRadius(compact ? 4 : 6)
    }
}

/// Danh sách chip (dùng cho hiển thị trong list chi tiêu).
struct TagChipsView: View {
    let tags: [String]
    var compact: Bool = false
    
    var body: some View {
        FlowLayout(spacing: compact ? 3 : 4) {
            ForEach(tags, id: \.self) { tag in
                TagChipView(tag: tag, compact: compact)
            }
        }
    }
}

// MARK: - FlowLayout (wrap chips)

struct FlowLayout: Layout {
    var spacing: CGFloat = 4
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, frame) in result.frames.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(frame.size)
            )
        }
    }
    
    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        let maxWidth = proposal.width ?? .infinity
        var frames: [CGRect] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var totalHeight: CGFloat = 0
        var totalWidth: CGFloat = 0
        
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            totalWidth = max(totalWidth, x - spacing)
            totalHeight = y + rowHeight
        }
        return (CGSize(width: totalWidth, height: totalHeight), frames)
    }
}

// MARK: - Note Tag Field (chip-based)

struct NoteTagField: View {
    @Binding var text: String
    let type: ExpenseType
    var placeholder: String = "Ghi chú"
    var isHighlighted: Bool = false
    
    @ObservedObject private var tagStore = ExpenseTagStore.shared
    @State private var tags: [String] = []
    @State private var input: String = ""
    @State private var showSuggestions = false
    @State private var isFocused = false
    @State private var isHoveringSuggestions = false
    @FocusState private var fieldFocused: Bool
    
    private var suggestions: [String] {
        let q = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return [] }
        let existing = Set(tags.map { $0.lowercased() })
        return tagStore.tags(for: type)
            .filter { $0.lowercased().contains(q) && !existing.contains($0.lowercased()) }
            .prefix(8)
            .map { $0 }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Chip container + input
            HStack(alignment: .top, spacing: 4) {
                FlowLayout(spacing: 4) {
                    ForEach(tags, id: \.self) { tag in
                        TagChipView(tag: tag, showRemove: true, compact: false) {
                            removeTag(tag)
                        }
                    }
                    
                    TextField(tags.isEmpty ? placeholder : "", text: $input)
                        .textFieldStyle(PlainTextFieldStyle())
                        .font(.system(size: 12))
                        .foregroundColor(.white)
                        .frame(minWidth: 60)
                        .focused($fieldFocused)
                        .onSubmit { commitInput() }
                        .onChange(of: input) { _, _ in
                            showSuggestions = fieldFocused && !suggestions.isEmpty
                        }
                        .onChange(of: fieldFocused) { _, focused in
                            isFocused = focused
                            if focused {
                                showSuggestions = !suggestions.isEmpty
                            } else if !isHoveringSuggestions {
                                // Commit pending text khi mất focus
                                if !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    commitInput()
                                }
                                showSuggestions = false
                            }
                        }
                }
            }
            .padding(isHighlighted ? 6 : 7)
            .frame(minHeight: 16, alignment: .leading)
            .background(Color(hex: "#202124"))
            .cornerRadius(4)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(isHighlighted ? Color(hex: "#1bb5d6") : Color(hex: "#4a4d53"), lineWidth: 1)
            )
            .contentShape(Rectangle())
            .onTapGesture {
                fieldFocused = true
            }
            
            // Suggestions
            if showSuggestions && !suggestions.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(suggestions, id: \.self) { tag in
                        Button {
                            addTag(tag)
                        } label: {
                            HStack {
                                Circle()
                                    .fill(TagColor.color(for: tag).opacity(0.7))
                                    .frame(width: 8, height: 8)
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
                    if !hovering && !fieldFocused {
                        showSuggestions = false
                    }
                }
            }
        }
        .onAppear {
            syncFromText()
        }
        .onChange(of: text) { _, newValue in
            // Chỉ sync khi text thay đổi từ bên ngoài (edit mode load)
            let currentJoined = tags.joined(separator: ", ")
            if newValue != currentJoined {
                syncFromText()
            }
        }
        .onChange(of: type) { _, _ in
            showSuggestions = fieldFocused && !suggestions.isEmpty
        }
    }
    
    private func syncFromText() {
        tags = ExpenseTagStore.splitTags(text)
        input = ""
    }
    
    private func commitInput() {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        addTag(trimmed)
    }
    
    private func addTag(_ tag: String) {
        let trimmed = tag.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let exists = tags.contains { $0.caseInsensitiveCompare(trimmed) == .orderedSame }
        if !exists {
            tags.append(trimmed)
            // Không gọi tagStore.addTag ở đây.
            // Tag chỉ được ghi vào store khi lưu expense (addExpense / updateExpense).
            updateBinding()
        }
        input = ""
        showSuggestions = false
        fieldFocused = true
    }
    
    private func removeTag(_ tag: String) {
        tags.removeAll { $0.caseInsensitiveCompare(tag) == .orderedSame }
        updateBinding()
    }
    
    private func updateBinding() {
        text = tags.joined(separator: ", ")
    }
}
