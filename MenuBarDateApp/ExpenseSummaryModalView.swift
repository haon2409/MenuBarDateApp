import SwiftUI

struct ExpenseSummaryModalView: View {
    @ObservedObject var viewModel: CalendarPopupViewModel
    @State private var expandedTypes: Set<ExpenseType> = []

    private var title: String {
        switch viewModel.expenseSummaryMode {
        case .month:
            return "Chi tiêu Tháng \(viewModel.currentMonth)/\(viewModel.currentYear)"
        case .year:
            return "Chi tiêu Năm \(viewModel.currentYear)"
        }
    }

    private var total: Int {
        switch viewModel.expenseSummaryMode {
        case .month: return viewModel.monthExpenseTotal
        case .year:  return viewModel.yearExpenseTotal
        }
    }

    private var breakdown: [(type: ExpenseType, total: Int)] {
        viewModel.expenseBreakdown(for: viewModel.expenseSummaryMode)
    }

    /// Tất cả khoản chi thuộc kỳ đang xem, sắp xếp theo ngày.
    private var expensesInPeriod: [ExpenseItem] {
        let prefix: String
        switch viewModel.expenseSummaryMode {
        case .month:
            prefix = String(format: "%04d-%02d", viewModel.currentYear, viewModel.currentMonth)
        case .year:
            prefix = String(format: "%04d-", viewModel.currentYear)
        }

        return viewModel.allExpenses
            .filter { $0.key.hasPrefix(prefix) }
            .sorted { $0.key < $1.key }
            .flatMap { $0.value }
    }

    /// Các tag đã thực sự được dùng trong kỳ, thuộc đúng loại chi tiêu.
    /// Loại bỏ tag trùng nhưng giữ thứ tự xuất hiện đầu tiên.
    private func tags(for type: ExpenseType) -> [String] {
        var seen = Set<String>()
        var result: [String] = []

        for expense in expensesInPeriod where expense.type == type {
            for tag in ExpenseTagStore.splitTags(expense.note ?? "") {
                if seen.insert(tag).inserted {
                    result.append(tag)
                }
            }
        }

        return result
    }

    private func toggleExpanded(_ type: ExpenseType) {
        withAnimation(.easeInOut(duration: 0.18)) {
            if expandedTypes.contains(type) {
                expandedTypes.remove(type)
            } else {
                expandedTypes.insert(type)
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header
            HStack {
                Text(title)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)

                Spacer()

                Button {
                    viewModel.closeExpenseSummary()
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
                Text(viewModel.formatAmount(total))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color(hex: "#fbbc04"))
            }
            .padding(.vertical, 4)

            Divider().background(Color(hex: "#4a4d53"))

            // Danh sách loại chi tiêu; nhấn vào một loại để mở danh sách tag.
            if breakdown.isEmpty {
                Text("Chưa có chi tiêu")
                    .font(.system(size: 12))
                    .foregroundColor(Color(hex: "#70757a"))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            } else {
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(breakdown, id: \.type) { item in
                            let isExpanded = expandedTypes.contains(item.type)
                            let usedTags = tags(for: item.type)

                            VStack(alignment: .leading, spacing: 0) {
                                Button {
                                    toggleExpanded(item.type)
                                } label: {
                                    HStack(spacing: 8) {
                                        Circle()
                                            .fill(item.type.color)
                                            .frame(width: 8, height: 8)

                                        Text(item.type.displayName)
                                            .font(.system(size: 12))
                                            .foregroundColor(.white)
                                            .lineLimit(1)

                                        Spacer()

                                        Text(viewModel.formatAmount(item.total))
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(item.type.color)

                                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                            .font(.system(size: 9, weight: .semibold))
                                            .foregroundColor(Color(hex: "#8b8d92"))
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 9)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(PlainButtonStyle())

                                if isExpanded {
                                    VStack(alignment: .leading, spacing: 6) {
                                        if usedTags.isEmpty {
                                            Text("Chưa có tag được sử dụng")
                                                .font(.system(size: 10))
                                                .foregroundColor(Color(hex: "#85888e"))
                                        } else {
                                            TagChipsView(tags: usedTags, compact: true)
                                        }
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 10)
                                    .padding(.top, 2)
                                    .padding(.bottom, 9)
                                    .background(Color(hex: "#202124"))
                                }
                            }
                            .background(Color(hex: "#202124"))
                            .cornerRadius(4)
                        }
                    }
                }
                .frame(maxHeight: 260)
            }
        }
        .padding(16)
        .frame(width: 380)
        .background(Color(hex: "#2c2f34"))
        .cornerRadius(8)
        .shadow(color: Color.black.opacity(0.5), radius: 15, x: 0, y: 4)
    }
}
