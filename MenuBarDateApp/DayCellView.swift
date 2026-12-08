import SwiftUI

struct DayCellView: View {
    let day: DayModel
    @ObservedObject var viewModel: CalendarPopupViewModel
    
    @State private var isHoveringDollar = false
    
    private var dayTotal: Int {
        viewModel.totalExpense(for: day.dateString)
    }
    
    private var dayExpenses: [ExpenseItem] {
        viewModel.allExpenses[day.dateString] ?? []
    }
    
    private var chartHeight: CGFloat { 95 }

    var body: some View {
        ZStack(alignment: .bottom) {
            // Biểu đồ nằm ở lớp nền, phủ toàn bộ chiều cao ô lịch.
            if !dayExpenses.isEmpty {
                ExpenseBarChartView(
                    expenses: dayExpenses,
                    height: chartHeight
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 2)
                .allowsHitTesting(false)
                .zIndex(0)
            }

            VStack(spacing: 2) {
            // Header Ngày
            HStack(alignment: .center, spacing: 2) {
                // Trái: $ + tổng rút gọn
                Button {
                        viewModel.openExpenseModal(dateStr: day.dateString)
                    } label: {
                        Group {
                            if dayTotal > 0 {
                                Text(viewModel.formatShortAmount(dayTotal))
                                    .font(.system(size: 9))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                            } else {
                                // Giữ vùng click khi chưa có chi tiêu
                                Text("$")
                                    .font(.system(size: 10, weight: .bold))
                                    .opacity(0.35)
                            }
                        }
                        .foregroundColor(dayTotal > 0 ? Color(hex: "#fbbc04") : Color(hex: "#70757a"))
                        .padding(.horizontal, 3)
                        .padding(.vertical, 1)
                        .background(isHoveringDollar ? Color.white.opacity(0.12) : Color.clear)
                        .cornerRadius(3)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .frame(minWidth: 28, alignment: .leading)
                    .onHover { hovering in
                        isHoveringDollar = hovering
                        if hovering {
                            NSCursor.pointingHand.push()
                        } else {
                            NSCursor.pop()
                        }
                    }
                
                Spacer(minLength: 0)
                
                // Giữa: Ngày
                Text("\(day.dayNumber)")
                    .font(.system(size: 15))
                    .frame(width: 22, height: 22)
                    .background(day.isToday ? Color(hex: "#fbbc04") : Color.clear)
                    .foregroundColor(day.isToday ? Color(hex: "#282a2e") : .white)
                    .clipShape(Circle())
                    .fontWeight(day.isToday ? .bold : .regular)
                
                Spacer(minLength: 0)
                
                // Phải: Âm lịch
                Text("\(day.lunarDay)/\(day.lunarMonth)")
                    .font(.system(size: 12))
                    .foregroundColor(Color(hex: "#70757a"))
                    .frame(minWidth: 28, alignment: .trailing)
            }
            .padding(.horizontal, 4)
            .padding(.top, 2)
            
            // List Items (Tasks & Events)
            ScrollView {
                VStack(spacing: 1) {
                    ForEach(day.items) { item in
                        ItemView(item: item, viewModel: viewModel)
                    }
                }
            }
            
            Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .zIndex(1)
        }
        .frame(height: 95)
        .background(day.isCurrentMonth ? Color(hex: "#2c2f34") : Color(hex: "#222428"))
        .opacity(day.isCurrentMonth ? 1.0 : 0.45)
        .cornerRadius(4)
        .overlay(
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color(hex: "#3b3e43"), lineWidth: 1)
        )
        .contextMenu {
            Button {
                viewModel.openAddModal(isTask: true, dateStr: day.dateString)
            } label: {
                Text("+ Task")
            }
            
            Button {
                viewModel.openAddModal(isTask: false, dateStr: day.dateString)
            } label: {
                Text("+ Event")
            }
            
            Button {
                viewModel.openExpenseModal(dateStr: day.dateString)
            } label: {
                Text("Chi tiêu")
            }
        }
    }
}

// MARK: - Expense Bar Chart (7 slot cố định + Ngưỡng)

struct ExpenseBarChartView: View {
    let expenses: [ExpenseItem]
    let height: CGFloat
    
    @ObservedObject private var config = ExpenseTypeConfig.shared
    
    private var totals: [ExpenseType: Int] {
        var dict: [ExpenseType: Int] = [:]
        for exp in expenses {
            dict[exp.type, default: 0] += exp.amount
        }
        return dict
    }
    
    var body: some View {
        GeometryReader { geo in
            let types = config.orderedTypes
            let barWidth = geo.size.width / 7
            // barThreshold là mức chi tiêu tương ứng 50% chiều cao ô.
            let threshold = max(config.barThreshold, 1)
            let availableHeight = min(height, geo.size.height)
            
            HStack(alignment: .bottom, spacing: 0) {
                ForEach(types, id: \.self) { type in
                    let amount = totals[type] ?? 0
                    let itemsOfType = expenses.filter { $0.type == type }
                    
                    ZStack(alignment: .bottom) {
                        // Vùng hit full height (max cột) — luôn nhận hover dù cột vẽ thấp
                        Rectangle()
                            .fill(Color.clear)
                            .frame(width: barWidth, height: availableHeight)
                            .contentShape(Rectangle())
                        
                        if amount > 0 {
                            // threshold = 50%; 2 * threshold = 100% chiều cao.
                            // Cột được giới hạn tối đa bằng chiều cao vùng biểu đồ.
                            let ratio = min(1.0, Double(amount) / (2.0 * Double(threshold)))
                            let barHeight = CGFloat(ratio) * availableHeight

                            ZStack {
                                Rectangle()
                                    .fill(type.color)

                                // Chỉ hiện nhãn khi cột cao từ 50% trở lên.
                                if ratio >= 0.5 {
                                    Text(formatAmount(amount))
                                        .font(.system(size: 9, weight: .semibold))
                                        .foregroundColor(.white)
                                        .lineLimit(1)
                                        .fixedSize()
                                        // Đặt kích thước trước khi xoay để chữ nằm
                                        // dọc trong cột, đọc từ dưới lên trên.
                                        .frame(
                                            width: barHeight,
                                            height: max(1, barWidth - 1)
                                        )
                                        .rotationEffect(.degrees(-90))
                                        .frame(
                                            width: max(1, barWidth - 1),
                                            height: barHeight
                                        )
                                }
                            }
                            .frame(
                                width: max(1, barWidth - 1),
                                height: barHeight,
                                alignment: .bottom
                            )
                        }
                    }
                    .frame(width: barWidth, height: availableHeight, alignment: .bottom)
                    .contentShape(Rectangle())
                    .help(amount > 0 ? tooltipText(type: type, items: itemsOfType, total: amount) : "")
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
    }
    
    private func tooltipText(type: ExpenseType, items: [ExpenseItem], total: Int) -> String {
        var lines: [String] = [type.displayName]
        for item in items {
            let tags = ExpenseTagStore.splitTags(item.note ?? "")
            let label = tags.isEmpty ? "Chi tiêu" : tags.joined(separator: " · ")
            lines.append("• \(label): \(formatAmount(item.amount))")
        }
        lines.append("────────")
        lines.append("Tổng: \(formatAmount(total))")
        return lines.joined(separator: "\n")
    }
    
    private func formatAmount(_ amount: Int) -> String {
        if amount >= 1_000_000 {
            return String(format: "%.1fM", Double(amount) / 1_000_000)
        } else if amount >= 1_000 {
            return String(format: "%.0fK", Double(amount) / 1_000)
        }
        return "\(amount)"
    }
}
// MARK: - ItemView

struct ItemView: View {
    let item: CalendarItem
    @ObservedObject var viewModel: CalendarPopupViewModel
    
    var body: some View {
        HStack {
            Text(item.title)
                .font(.system(size: 11))
                .lineLimit(1)
                .truncationMode(.tail)
            
            Spacer()
            
            Button(action: {
                Task {
                    await viewModel.deleteItem(item)
                }
            }) {
                Text("×")
                    .font(.system(size: 11, weight: .bold))
            }
            .buttonStyle(PlainButtonStyle())
            .foregroundColor(item.type == .event ? .black : .white)
            .opacity(0.7)
        }
        .padding(.horizontal, 3)
        .padding(.vertical, 1)
        .background(item.type == .event ? Color(hex: "#1bb5d6") : Color(hex: "#3b5998"))
        .foregroundColor(item.type == .event ? .black : .white)
        .cornerRadius(2)
        .strikethrough(item.isCompleted)
        .opacity(item.isCompleted ? 0.7 : 1.0)
        .help(item.description?.isEmpty == false ? "\(item.title)\n\(item.description!)" : item.title)
        .contextMenu {
            if item.type == .task {
                Button {
                    viewModel.openEditModal(for: item)
                } label: {
                    Text("Edit")
                }
                
                Button {
                    Task {
                        await viewModel.toggleTaskStatus(item)
                    }
                } label: {
                    Text(item.isCompleted ? "Mark Incomplete" : "Mark Complete")
                }
            }
        }
    }
}
