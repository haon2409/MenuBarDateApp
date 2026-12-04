import SwiftUI
import Combine

struct CalendarPopupView: View {
    @ObservedObject var viewModel: CalendarPopupViewModel
    
    // Hệ màu tái tạo từ popup.css
    let bgColor = Color(hex: "#282a2e")
    let cyanColor = Color(hex: "#1bb5d6")
    let orangeColor = Color(hex: "#fbbc04")
    let redColor = Color(hex: "#ff4d4d")
    let cellBgColor = Color(hex: "#2c2f34")
    let cellOtherMonthColor = Color(hex: "#222428")
    
    let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
    
    var body: some View {
        ZStack {
            bgColor.ignoresSafeArea()
            
            VStack(spacing: 12) {
                // MARK: - Header
                HStack {
                    // 1. Tháng + Tổng tháng + Năm + Tổng năm
                    HStack(spacing: 6) {
                        // Picker Tháng
                        Picker("", selection: Binding(
                            get: { viewModel.currentMonth },
                            set: { viewModel.setMonth($0) }
                        )) {
                            ForEach(1...12, id: \.self) { month in
                                Text("Tháng \(month)").tag(month)
                            }
                        }
                        .pickerStyle(.menu)
                        .labelsHidden()
                        .accentColor(.white)
                        .disabled(viewModel.isLoading)
                        
                        // Tổng chi tiêu Tháng (click → summary)
                        Button {
                            viewModel.openExpenseSummary(mode: .month)
                        } label: {
                            Text(viewModel.formatShortAmount(viewModel.monthExpenseTotal))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(orangeColor)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Color(hex: "#3a3d42"))
                                .cornerRadius(4)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .help("Chi tiết chi tiêu tháng")
                        
                        // Picker Năm
                        Picker("", selection: Binding(
                            get: { viewModel.currentYear },
                            set: { viewModel.setYear($0) }
                        )) {
                            ForEach(viewModel.yearRange, id: \.self) { year in
                                Text(String(year)).tag(year)
                            }
                        }
                        .pickerStyle(.menu)
                        .labelsHidden()
                        .accentColor(.white)
                        .disabled(viewModel.isLoading)
                        
                        // Tổng chi tiêu Năm (click → summary)
                        Button {
                            viewModel.openExpenseSummary(mode: .year)
                        } label: {
                            Text(viewModel.formatShortAmount(viewModel.yearExpenseTotal))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(orangeColor)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Color(hex: "#3a3d42"))
                                .cornerRadius(4)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .help("Chi tiết chi tiêu năm")
                    }
                    .layoutPriority(1)
                    
                    // 2. Progress giữa
                    if viewModel.isLoading {
                        ProgressView()
                            .progressViewStyle(LinearProgressViewStyle(tint: cyanColor))
                            .padding(.horizontal, 16)
                    } else {
                        Spacer()
                    }
                    
                    // 3. Cụm nút Control
                    HStack(spacing: 8) {
                        // Nút Expense Type Settings ($)
                        Button {
                            viewModel.showExpenseSettings = true
                        } label: {
                            Image(systemName: "dollarsign.circle")
                                .font(.system(size: 13))
                                .frame(width: 30, height: 30)
                                .background(Color(hex: "#4a4d53"))
                                .foregroundColor(.white)
                                .cornerRadius(6)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .help("Cài đặt loại chi tiêu")
                        
                        Button(action: {
                            viewModel.login()
                        }) {
                            if viewModel.isLoggedIn {
                                if let nsImage = viewModel.profileImage {
                                    Image(nsImage: nsImage)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 24, height: 24)
                                        .clipShape(Circle())
                                } else {
                                    Image(systemName: "person.crop.circle")
                                        .resizable()
                                        .frame(width: 24, height: 24)
                                        .foregroundColor(.gray)
                                }
                            } else {
                                Image(systemName: "arrow.right.square")
                                    .padding(6)
                            }
                        }
                        .help(viewModel.isLoggedIn ? "logout" : "login")
                        .buttonStyle(PlainButtonStyle())
                        
                        HStack(spacing: 4) {
                            navButton(icon: "arrow.left", action: { viewModel.changeMonth(by: -1) })
                                .disabled(viewModel.isLoading)
                            
                            navButton(icon: "circle.fill", action: viewModel.goToToday)
                                .disabled(Calendar.current.isDate(viewModel.currentDate, equalTo: Date(), toGranularity: .month) || viewModel.isLoading)
                            
                            navButton(icon: "arrow.right", action: { viewModel.changeMonth(by: 1) })
                                .disabled(viewModel.isLoading)
                        }
                    }
                }
                .padding(.top, 12)
                
                // MARK: - Weekdays
                HStack(spacing: 4) {
                    ForEach(["T2", "T3", "T4", "T5", "T6", "T7", "CN"], id: \.self) { day in
                        Text(day)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(day == "CN" ? redColor : (day == "T7" ? orangeColor : cyanColor))
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.bottom, 4)
                
                // MARK: - Days Grid
                LazyVGrid(columns: columns, spacing: 4) {
                    ForEach($viewModel.days) { $day in
                        DayCellView(day: day, viewModel: viewModel)
                    }
                }
                
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 12)
            
            // MARK: - Modal Layer
            if viewModel.showAddModal {
                Color.black.opacity(0.6).ignoresSafeArea()
                AddModalView(viewModel: viewModel)
            }
            
            if viewModel.showExpenseModal {
                Color.black.opacity(0.6).ignoresSafeArea()
                ExpenseModalView(viewModel: viewModel)
            }
            
            if viewModel.showExpenseSummaryModal {
                Color.black.opacity(0.6).ignoresSafeArea()
                ExpenseSummaryModalView(viewModel: viewModel)
            }
            
            if viewModel.showExpenseSettings {
                Color.black.opacity(0.6).ignoresSafeArea()
                ExpenseSettingsView(viewModel: viewModel)
            }
        }
        .frame(width: 770, height: viewModel.popupHeight)
        .onAppear {
            viewModel.onPopupAppear()
        }
    }
    
    private func navButton(icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .frame(width: 30, height: 30)
                .background(Color(hex: "#4a4d53"))
                .foregroundColor(.white)
                .cornerRadius(6)
        }
        .buttonStyle(PlainButtonStyle())
        .focusable(false)
    }
}

// MARK: - Expense Type Settings Panel

struct ExpenseSettingsView: View {
    @ObservedObject var viewModel: CalendarPopupViewModel
    @ObservedObject private var config = ExpenseTypeConfig.shared
    
    /// Bản nháp tên đang chỉnh (rawValue → text)
    @State private var draftNames: [String: String] = [:]
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Cài đặt loại chi tiêu")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                Spacer()
                Button {
                    viewModel.showExpenseSettings = false
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white.opacity(0.7))
                        .frame(width: 24, height: 24)
                        .background(Color.white.opacity(0.12))
                        .clipShape(Circle())
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color(hex: "#1f2124"))
            
            VStack(alignment: .leading, spacing: 10) {
                Text("Kéo / dùng mũi tên để sắp xếp. Loại đứng đầu là mặc định khi thêm chi tiêu mới.")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)
                
                // Danh sách 7 loại
                VStack(spacing: 6) {
                    ForEach(Array(config.orderedTypes.enumerated()), id: \.element.id) { index, type in
                        HStack(spacing: 8) {
                            // Màu
                            Circle()
                                .fill(type.color)
                                .frame(width: 10, height: 10)
                            
                            // Tên (editable)
                            TextField(type.rawValue, text: Binding(
                                get: { draftNames[type.rawValue] ?? type.displayName },
                                set: { draftNames[type.rawValue] = $0 }
                            ))
                            .textFieldStyle(.plain)
                            .font(.system(size: 12))
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(Color(hex: "#202124"))
                            .cornerRadius(4)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
                            )
                            
                            // Badge mặc định
                            if index == 0 {
                                Text("Mặc định")
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundColor(Color(hex: "#1bb5d6"))
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Color(hex: "#1bb5d6").opacity(0.15))
                                    .cornerRadius(3)
                            }
                            
                            // Move up / down
                            VStack(spacing: 2) {
                                Button {
                                    config.moveUp(type)
                                    loadDrafts()
                                } label: {
                                    Image(systemName: "chevron.up")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(index == 0 ? .gray.opacity(0.4) : .white.opacity(0.8))
                                        .frame(width: 22, height: 16)
                                }
                                .buttonStyle(PlainButtonStyle())
                                .disabled(index == 0)
                                
                                Button {
                                    config.moveDown(type)
                                    loadDrafts()
                                } label: {
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(index == config.orderedTypes.count - 1 ? .gray.opacity(0.4) : .white.opacity(0.8))
                                        .frame(width: 22, height: 16)
                                }
                                .buttonStyle(PlainButtonStyle())
                                .disabled(index == config.orderedTypes.count - 1)
                            }
                        }
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                    }
                }
                
                HStack(spacing: 10) {
                    Button("Lưu") {
                        saveAll()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    
                    Button("Đặt lại mặc định") {
                        config.resetToDefaults()
                        loadDrafts()
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    
                    Spacer()
                }
                .padding(.top, 4)
            }
            .padding(16)

            Divider().background(Color.white.opacity(0.15))

            HStack {
                Text("Ngưỡng")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.85))
                    .frame(width: 70, alignment: .leading)
                
                TextField("1000000", text: Binding(
                    get: { String(config.barThreshold) },
                    set: { newVal in
                        let cleaned = newVal.filter { $0.isNumber }
                        if let v = Int(cleaned), v > 0 {
                            config.barThreshold = v
                        }
                    }
                ))
                .textFieldStyle(.plain)
                .font(.system(size: 12, design: .monospaced))
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Color(hex: "#1f2124"))
                .cornerRadius(5)
                .foregroundColor(.white)
                .frame(width: 110)
                
                Text("Chiều cao max của cột")
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.4))
            }
        }
        .frame(width: 420)
        .background(Color(hex: "#2c2f34"))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.5), radius: 20)
        .onAppear {
            loadDrafts()
        }
    }
    
    private func loadDrafts() {
        var dict: [String: String] = [:]
        for type in config.orderedTypes {
            dict[type.rawValue] = type.displayName
        }
        draftNames = dict
    }
    
    private func applyDraftName(for type: ExpenseType) {
        if let name = draftNames[type.rawValue] {
            config.setDisplayName(type, name: name)
        }
    }
    
    private func saveAll() {
        for type in ExpenseType.allCases {
            if let name = draftNames[type.rawValue] {
                config.setDisplayName(type, name: name)
            }
        }
        viewModel.objectWillChange.send()
        viewModel.showExpenseSettings = false
    }
}

// MARK: - Button styles

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(Color(hex: "#1bb5d6").opacity(configuration.isPressed ? 0.7 : 1))
            .cornerRadius(6)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12))
            .foregroundColor(.white.opacity(0.85))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.white.opacity(configuration.isPressed ? 0.08 : 0.12))
            .cornerRadius(6)
    }
}
