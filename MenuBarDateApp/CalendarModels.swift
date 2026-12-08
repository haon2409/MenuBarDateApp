import Foundation
import SwiftUI
import Combine

// Đặt extension trực tiếp ở đây
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: Double(a) / 255)
    }
}

enum ItemType {
    case event, task
}

struct CalendarItem: Identifiable {
    let id: String
    var title: String
    var description: String?
    var type: ItemType
    var isCompleted: Bool = false
    var dateString: String
}

struct DayModel: Identifiable {
    let id = UUID()
    let date: Date
    let dayNumber: Int
    let lunarDay: Int
    let lunarMonth: Int
    let isCurrentMonth: Bool
    let isToday: Bool
    var items: [CalendarItem]
    var dateString: String
}

// MARK: - Expense Type
enum ExpenseType: String, Codable, CaseIterable, Identifiable {
    case utility = "Điện + Nước + Rác + Internet + 5G"
    case daily = "Ăn uống, tiêu dùng, đi lại"
    case shopping = "Mua sắm (ngoài thiết yếu)"
    case love = "Love"
    case family = "Family (Quà Tết, SN)"
    case medical = "Viện phí"
    case other = "Phát sinh (bảo trì, sửa chữa, hiếu hỷ, đám tiệc,...)"
    
    var id: String { rawValue }
    
    /// Tên hiển thị (có thể đã được người dùng chỉnh trong Settings)
    var displayName: String {
        ExpenseTypeConfig.shared.displayName(for: self)
    }
    
    var color: Color {
        switch self {
        case .utility:   return Color(hex: "#FF9500") // Cam
        case .daily:     return Color(hex: "#34C759") // Xanh lá
        case .shopping:  return Color(hex: "#AF52DE") // Tím
        case .love:      return Color(hex: "#FF2D55") // Hồng
        case .family:    return Color(hex: "#007AFF") // Xanh dương
        case .medical:   return Color(hex: "#FF3B30") // Đỏ
        case .other:     return Color(hex: "#8E8E93") // Xám
        }
    }
}

// MARK: - Expense Type Config (tên + thứ tự, lưu UserDefaults)
final class ExpenseTypeConfig: ObservableObject {
    private let thresholdKey = "expenseBarThreshold"

    /// Ngưỡng chiều cao tối đa của cột (mặc định 1.000.000)
    @Published var barThreshold: Int = 1_000_000 {
        didSet {
            if barThreshold < 1 { barThreshold = 1 }
            save()
        }
    }
    
    static let shared = ExpenseTypeConfig()
    
    private let namesKey = "expenseTypeCustomNames"
    private let orderKey = "expenseTypeOrder"
    
    /// rawValue → tên hiển thị tuỳ chỉnh
    @Published private(set) var customNames: [String: String] = [:]
    
    /// Thứ tự các loại (rawValue). Phần tử đầu = loại mặc định khi thêm chi tiêu mới.
    @Published private(set) var orderedRawValues: [String] = ExpenseType.allCases.map(\.rawValue)
    
    private init() {
        load()
    }
    
    var orderedTypes: [ExpenseType] {
        let mapped = orderedRawValues.compactMap { ExpenseType(rawValue: $0) }
        // Đảm bảo đủ 7 case (phòng dữ liệu cũ / corrupt)
        let missing = ExpenseType.allCases.filter { type in !mapped.contains(type) }
        return mapped + missing
    }
    
    /// Loại mặc định = loại đứng đầu danh sách
    var defaultType: ExpenseType {
        orderedTypes.first ?? .other
    }
    
    func displayName(for type: ExpenseType) -> String {
        let name = customNames[type.rawValue]?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let name, !name.isEmpty { return name }
        return type.rawValue
    }
    
    func setDisplayName(_ type: ExpenseType, name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || trimmed == type.rawValue {
            customNames.removeValue(forKey: type.rawValue)
        } else {
            customNames[type.rawValue] = trimmed
        }
        objectWillChange.send()
        save()
    }
    
    func move(from source: IndexSet, to destination: Int) {
        var order = orderedTypes
        order.move(fromOffsets: source, toOffset: destination)
        orderedRawValues = order.map(\.rawValue)
        objectWillChange.send()
        save()
    }
    
    func moveUp(_ type: ExpenseType) {
        guard let idx = orderedTypes.firstIndex(of: type), idx > 0 else { return }
        var order = orderedTypes
        order.swapAt(idx, idx - 1)
        orderedRawValues = order.map(\.rawValue)
        objectWillChange.send()
        save()
    }
    
    func moveDown(_ type: ExpenseType) {
        guard let idx = orderedTypes.firstIndex(of: type), idx < orderedTypes.count - 1 else { return }
        var order = orderedTypes
        order.swapAt(idx, idx + 1)
        orderedRawValues = order.map(\.rawValue)
        objectWillChange.send()
        save()
    }
    
    func resetToDefaults() {
        customNames = [:]
        orderedRawValues = ExpenseType.allCases.map(\.rawValue)
        objectWillChange.send()
        save()
    }
    
    private func load() {
        if let data = UserDefaults.standard.data(forKey: namesKey),
           let dict = try? JSONDecoder().decode([String: String].self, from: data) {
            customNames = dict
        }
        if let arr = UserDefaults.standard.stringArray(forKey: orderKey), !arr.isEmpty {
            orderedRawValues = arr
        }
        
        let saved = UserDefaults.standard.integer(forKey: thresholdKey)
            barThreshold = saved > 0 ? saved : 1_000_000
    }
    
    private func save() {
        if let data = try? JSONEncoder().encode(customNames) {
            UserDefaults.standard.set(data, forKey: namesKey)
        }
        UserDefaults.standard.set(orderedRawValues, forKey: orderKey)
        UserDefaults.standard.set(barThreshold, forKey: thresholdKey)
    }
}

// MARK: - Expense
struct ExpenseItem: Identifiable, Codable, Equatable {
    let id: String
    var amount: Int
    var note: String?
    var dateString: String
    var type: ExpenseType
    
    init(id: String, amount: Int, note: String?, dateString: String, type: ExpenseType = .other) {
        self.id = id
        self.amount = amount
        self.note = note
        self.dateString = dateString
        self.type = type
    }
}

// MARK: - Expense Note Tags (theo từng loại chi tiêu)

final class ExpenseTagStore: ObservableObject {
    static let shared = ExpenseTagStore()
    
    private let storageKey = "expenseNoteTagsByType"
    
    /// rawValue của ExpenseType → danh sách tag (unique, sorted, phân biệt hoa/thường)
    @Published private(set) var tagsByType: [String: [String]] = [:]
    
    private init() {
        load()
    }
    
    func tags(for type: ExpenseType) -> [String] {
        tagsByType[type.rawValue] ?? []
    }
    
    /// Tách chuỗi theo dấu phẩy thành các tag riêng.
    static func splitTags(_ text: String) -> [String] {
        text
            .split(separator: ",", omittingEmptySubsequences: true)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
    
    /// Xác định vùng tag chứa vị trí con trỏ (NSRange dùng chỉ số UTF-16 của AppKit).
    /// Chỉ dấu phẩy mới là ranh giới tag; các tag khác trong chuỗi không bị ảnh hưởng.
    static func tokenRange(in text: String, selection: NSRange) -> NSRange {
        let nsText = text as NSString
        let caret = min(max(selection.location, 0), nsText.length)

        let leftSearch = NSRange(location: 0, length: caret)
        let leftComma = nsText.range(of: ",", options: .backwards, range: leftSearch)
        let rawStart = leftComma.location == NSNotFound ? 0 : NSMaxRange(leftComma)

        let rightSearch = NSRange(location: caret, length: nsText.length - caret)
        let rightComma = nsText.range(of: ",", options: [], range: rightSearch)
        let rawEnd = rightComma.location == NSNotFound ? nsText.length : rightComma.location

        var start = rawStart
        var end = max(rawStart, rawEnd)
        let whitespace = CharacterSet.whitespacesAndNewlines

        while start < end,
              let scalar = UnicodeScalar(nsText.character(at: start)),
              whitespace.contains(scalar) {
            start += 1
        }
        while end > start,
              let scalar = UnicodeScalar(nsText.character(at: end - 1)),
              whitespace.contains(scalar) {
            end -= 1
        }
        return NSRange(location: start, length: end - start)
    }

    /// Nội dung tag tại vị trí con trỏ, không mặc định lấy tag cuối cùng.
    static func currentToken(from text: String, selection: NSRange) -> String {
        let range = tokenRange(in: text, selection: selection)
        return (text as NSString).substring(with: range)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Gợi ý cho tag đang chứa con trỏ. Rỗng nếu tag hiện tại chưa có ký tự.
    /// Filter gợi ý vẫn không phân biệt hoa/thường để dễ gõ, nhưng tag lưu thì phân biệt.
    func suggestions(for query: String, selection: NSRange, type: ExpenseType) -> [String] {
        let token = Self.currentToken(from: query, selection: selection)
        guard !token.isEmpty else { return [] }
        let lower = token.lowercased()
        return tags(for: type)
            .filter { $0.lowercased().contains(lower) }
            .prefix(10)
            .map { $0 }
    }
    
    /// Thêm một hoặc nhiều tag (tách theo dấu phẩy). Bỏ qua chuỗi rỗng / trùng (phân biệt hoa/thường).
    func addTag(_ tag: String, for type: ExpenseType) {
        let parts = Self.splitTags(tag)
        guard !parts.isEmpty else { return }
        
        var list = tagsByType[type.rawValue] ?? []
        var changed = false
        for part in parts {
            if !list.contains(part) {
                list.append(part)
                changed = true
            }
        }
        guard changed else { return }
        list.sort { $0.localizedCompare($1) == .orderedAscending }
        tagsByType[type.rawValue] = list
        save()
    }
    
    /// Xoá các tag ứng viên nếu không còn được sử dụng trong khoản chi nào
    /// thuộc cùng loại chi tiêu. Chỉ theo dõi các tag bị ảnh hưởng và dừng quét
    /// ngay khi đã tìm thấy tất cả tag ứng viên còn được sử dụng.
    func removeTagsIfUnused(
        _ candidates: [String],
        for type: ExpenseType,
        in allExpenses: [String: [ExpenseItem]]
    ) {
        let candidateSet = Set(candidates)
        guard !candidateSet.isEmpty else { return }

        var stillInUse = Set<String>()

        // Không tạo Set chứa toàn bộ tag trong ứng dụng; chỉ tìm các tag ứng viên.
        // Có thể dừng sớm nếu tất cả tag ứng viên đều vẫn còn được sử dụng.
        for items in allExpenses.values {
            for item in items where item.type == type {
                for tag in Self.splitTags(item.note ?? "") where candidateSet.contains(tag) {
                    stillInUse.insert(tag)
                }
            }

            if stillInUse.count == candidateSet.count {
                return
            }
        }

        let tagsToRemove = candidateSet.subtracting(stillInUse)
        guard !tagsToRemove.isEmpty else { return }

        let current = tagsByType[type.rawValue] ?? []
        let updated = current.filter { !tagsToRemove.contains($0) }
        guard updated.count != current.count else { return }

        if updated.isEmpty {
            tagsByType.removeValue(forKey: type.rawValue)
        } else {
            tagsByType[type.rawValue] = updated
        }
        save()
    }

    /// Đồng bộ danh sách tag với dữ liệu chi tiêu hiện tại.
    /// Dùng Set để loại trùng trong một lượt duyệt, sau đó chỉ sắp xếp một lần.
    /// Tag không còn xuất hiện trong khoản chi nào sẽ bị xoá khỏi UserDefaults.
    func seedFromExpenses(_ all: [String: [ExpenseItem]]) {
        var tagsByTypeSets: [String: Set<String>] = [:]

        for items in all.values {
            for item in items {
                let parts = Self.splitTags(item.note ?? "")
                guard !parts.isEmpty else { continue }

                var typeTags = tagsByTypeSets[item.type.rawValue, default: []]
                typeTags.formUnion(parts)
                tagsByTypeSets[item.type.rawValue] = typeTags
            }
        }

        var rebuilt: [String: [String]] = [:]
        for (typeKey, tagSet) in tagsByTypeSets {
            rebuilt[typeKey] = tagSet.sorted {
                $0.localizedCompare($1) == .orderedAscending
            }
        }

        guard rebuilt != tagsByType else { return }
        tagsByType = rebuilt
        save()
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let dict = try? JSONDecoder().decode([String: [String]].self, from: data) else {
            tagsByType = [:]
            return
        }
        tagsByType = dict
        migrateSplitCommaTags()
    }
    
    /// Tách các tag cũ còn chứa dấu phẩy thành tag riêng (một lần khi load).
    private func migrateSplitCommaTags() {
        var changed = false
        var newDict = tagsByType
        for (key, list) in tagsByType {
            var result: [String] = []
            for tag in list {
                if tag.contains(",") {
                    let parts = Self.splitTags(tag)
                    for p in parts {
                        if !result.contains(p) {
                            result.append(p)
                        }
                    }
                    changed = true
                } else if !result.contains(tag) {
                    result.append(tag)
                }
            }
            result.sort { $0.localizedCompare($1) == .orderedAscending }
            newDict[key] = result
        }
        if changed {
            tagsByType = newDict
            save()
        }
    }
    
    private func save() {
        if let data = try? JSONEncoder().encode(tagsByType) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}

// MARK: - Tag color (hash ổn định từ tên tag)

enum TagColor {
    /// Bảng màu cố định, phù hợp dark theme (độ bão hòa vừa phải).
    private static let palette: [Color] = [
        Color(hex: "#5cdbff"), // cyan
        Color(hex: "#ff6b6b"), // red
        Color(hex: "#51cf66"), // green
        Color(hex: "#fcc419"), // yellow
        Color(hex: "#da77f2"), // purple
        Color(hex: "#ff922b"), // orange
        Color(hex: "#20c997"), // teal
        Color(hex: "#748ffc"), // indigo
        Color(hex: "#f06595"), // pink
        Color(hex: "#94d82d"), // lime
        Color(hex: "#66d9e8"), // sky
        Color(hex: "#e599f7"), // violet
    ]
    
    /// Cùng tên tag (phân biệt hoa thường) cho cùng một màu.
    static func color(for tag: String) -> Color {
        let key = tag.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return palette[0] }
        var hash: UInt64 = 5381
        for scalar in key.unicodeScalars {
            hash = ((hash << 5) &+ hash) &+ UInt64(scalar.value)
        }
        return palette[Int(hash % UInt64(palette.count))]
    }
}
