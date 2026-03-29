//  TaskTide App
//  ContentView.swift
//  TaskTide
//
//  Created by MACBOOK on 26/03/2026.
//

import SwiftUI
import AuthenticationServices

struct DayPlan: Identifiable {
    let id: UUID
    let day: String
    let focus: String
    var isDone: Bool
    var isPinned: Bool

    init(id: UUID = UUID(), day: String, focus: String, isDone: Bool, isPinned: Bool = false) {
        self.id = id
        self.day = day
        self.focus = focus
        self.isDone = isDone
        self.isPinned = isPinned
    }
}

struct DayTheme {
    let cardBackground: Color
    let accent: Color
    let headerText: Color
    let bodyText: Color
    let secondaryText: Color
}

enum AuthMode {
    case signIn
    case signUp
}

struct ContentView: View {
    private let allDays: [String] = [
        "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"
    ]

    private let themeDays: [String] = [
        "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"
    ]

    @State private var weekPlans: [DayPlan] = [
        DayPlan(day: "Monday", focus: "Gym 9am", isDone: true),
        DayPlan(day: "Monday", focus: "Read 10 pages", isDone: false),
        DayPlan(day: "Tuesday", focus: "Design review", isDone: false),
        DayPlan(day: "Thursday", focus: "Team sync", isDone: false),
        DayPlan(day: "Sunday", focus: "Plan next week", isDone: false)
    ]
    @State private var plansByWeekOffset: [Int: [DayPlan]] = [:]

    @State private var showingForm = false
    @State private var showingSettings = false
    @State private var editingPlanID: UUID?
    @State private var formDay = "Sunday"
    @State private var formFocus = ""
    @State private var isLoggedIn = true
    @State private var profileName = "Alex Morgan"
    @State private var profileEmail = "alex@weekflow.app"
    @State private var authProvider = "Email / Phone"
    @State private var authMode: AuthMode = .signIn
    @State private var authNameInput = ""
    @State private var authContactInput = ""
    @State private var authPasswordInput = ""
    @State private var authErrorMessage = ""
    @State private var animateCards = false
    @State private var expandedDay: String?
    @State private var selectedCalendarDay: String?
    @State private var selectedWeekOffset = 0
    @State private var inlineComposerDay: String?
    @State private var inlineTaskText = ""
    @FocusState private var isInlineTaskFieldFocused: Bool
    @FocusState private var isAuthFieldFocused: Bool
    @AppStorage("isDarkThemeEnabled") private var isDarkThemeEnabled = false

    private var orderedDays: [String] {
        allDays
    }

    private var displayDays: [String] {
        let today = orderedDays.contains(todayDayName) ? todayDayName : "Sunday"
        guard let startIndex = orderedDays.firstIndex(of: today) else { return orderedDays }
        return Array(orderedDays[startIndex...] + orderedDays[..<startIndex])
    }

    private var isEditing: Bool {
        editingPlanID != nil
    }

    private var todayDayName: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        return formatter.string(from: Date())
    }

    private var monthTitleText: String {
        let calendar = Calendar.current
        let visibleDate = calendar.date(byAdding: .day, value: selectedWeekOffset * 7, to: Date()) ?? Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: visibleDate)
    }

    private var stripDates: [Date] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (-1825...1825).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
    }

    private var brandTitleText: some View {
        Text("Task Tide")
            .font(.system(size: 28, weight: .black, design: .rounded))
            .tracking(0.35)
            .foregroundStyle(
                LinearGradient(
                    colors: isDarkThemeEnabled
                        ? [Color.white, Color(red: 0.78, green: 0.84, blue: 1.0)]
                        : [Color(red: 0.08, green: 0.15, blue: 0.35), Color(red: 0.14, green: 0.3, blue: 0.62)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
    }

    var body: some View {
        Group {
            if isLoggedIn {
                mainPlannerView
            } else {
                authView
            }
        }
        .preferredColorScheme(isDarkThemeEnabled ? .dark : .light)
    }

    private var mainPlannerView: some View {
        NavigationView {
            ZStack {
                liquidBackground
                    .ignoresSafeArea()

                ScrollView {
                    LazyVStack(spacing: 12) {
                        weekCalendarHeader
                        ForEach(Array(displayDays.enumerated()), id: \.element) { index, day in
                            dayCard(for: day, index: index)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 12)
                    .padding(.bottom, 88)
                }

                if let selectedCalendarDay {
                    Color.black.opacity(isDarkThemeEnabled ? 0.28 : 0.18)
                        .ignoresSafeArea()
                        .transition(.opacity)
                        .onTapGesture {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                self.selectedCalendarDay = nil
                            }
                        }

                    dayTasksPopup(for: selectedCalendarDay)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 18)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity))
                }

            }
            .safeAreaInset(edge: .bottom) {
                HStack {
                    Spacer()
                    Button {
                        beginInlineAdd(for: todayDayName)
                    } label: {
                        Image(systemName: "plus")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 54, height: 54)
                            .background(Color.blue, in: Circle())
                            .shadow(color: Color.black.opacity(0.2), radius: 8, y: 4)
                    }
                    .accessibilityLabel("Add Task")
                    .accessibilityIdentifier("addTaskFAB")
                    .padding(.trailing, 18)
                    .padding(.bottom, 4)
                }
                .background(.clear)
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    brandTitleText
                        .font(.system(size: 26, weight: .black, design: .rounded))
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.subheadline)
                    }
                    .padding(8)
                    .background(.ultraThinMaterial, in: Circle())
                    .accessibilityIdentifier("settingsButton")
                }
            }
            .sheet(isPresented: $showingForm) {
                planForm
            }
            .sheet(isPresented: $showingSettings) {
                settingsSheet
            }
            .onAppear {
                plansByWeekOffset[0] = weekPlans
                withAnimation(.spring(response: 0.7, dampingFraction: 0.82)) {
                    animateCards = true
                }
            }
            .animation(.spring(response: 0.36, dampingFraction: 0.85), value: selectedCalendarDay)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var authView: some View {
        NavigationView {
            ZStack {
                liquidBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        brandTitleText
                            .font(.system(size: 36, weight: .black, design: .rounded))

                        Text("Sign in or create an account")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        VStack(spacing: 12) {
                            if authMode == .signUp {
                                TextField("Full name", text: $authNameInput)
                                    .textContentType(.name)
                                    .textFieldStyle(.roundedBorder)
                            }

                            TextField("Email or phone", text: $authContactInput)
                                .textContentType(.username)
                                .keyboardType(.emailAddress)
                                .autocapitalization(.none)
                                .textFieldStyle(.roundedBorder)
                                .focused($isAuthFieldFocused)

                            SecureField("Password", text: $authPasswordInput)
                                .textContentType(.password)
                                .textFieldStyle(.roundedBorder)

                            if !authErrorMessage.isEmpty {
                                Text(authErrorMessage)
                                    .font(.footnote)
                                    .foregroundStyle(.red)
                            }

                            Button(authMode == .signIn ? "Sign In" : "Sign Up") {
                                handleEmailPhoneAuth()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.blue)
                            .frame(maxWidth: .infinity)
                        }
                        .padding()
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                        SignInWithAppleButton(.signIn) { request in
                            request.requestedScopes = [.fullName, .email]
                        } onCompletion: { result in
                            handleAppleSignIn(result)
                        }
                        .signInWithAppleButtonStyle(isDarkThemeEnabled ? .white : .black)
                        .frame(height: 46)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                        Button {
                            handleGoogleSignIn()
                        } label: {
                            HStack {
                                Image(systemName: "globe")
                                Text("Continue with Google")
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .frame(height: 46)

                        Button(authMode == .signIn ? "Need an account? Sign Up" : "Already have an account? Sign In") {
                            authMode = authMode == .signIn ? .signUp : .signIn
                            authErrorMessage = ""
                        }
                        .font(.footnote)
                    }
                    .padding()
                }
            }
            .navigationTitle("Account")
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var weekCalendarHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(monthTitleText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .accessibilityIdentifier("monthTitle")

                Spacer()

                Button("Today") {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.84)) {
                        selectWeek(0)
                        selectedCalendarDay = todayDayName
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.blue.opacity(isDarkThemeEnabled ? 0.75 : 0.9))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 10) {
                    ForEach(stripDates, id: \.self) { date in
                        let day = dayName(from: date)
                        let isSelectedWeek = weekOffset(for: date) == selectedWeekOffset
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.84)) {
                                selectWeek(weekOffset(for: date))
                                selectedCalendarDay = day
                            }
                        } label: {
                            VStack(spacing: 3) {
                                Text(shortDayLabel(from: date))
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Text(dayOfMonth(from: date))
                                    .font(.callout.weight(isSelectedWeek ? .bold : .medium))
                                    .foregroundStyle(.primary)
                            }
                            .frame(width: 44, height: 52)
                            .background(
                                .ultraThinMaterial,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke((isSelectedWeek ? dayTheme(for: day).accent : .clear).opacity(0.65), lineWidth: 1.2)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .accessibilityIdentifier("dateStrip")
            .contentShape(Rectangle())
            .simultaneousGesture(
                DragGesture(minimumDistance: 24)
                    .onEnded { value in
                        guard abs(value.translation.width) > abs(value.translation.height) else { return }
                        let weekShift = Int((-value.translation.width / 120).rounded())
                        guard weekShift != 0 else { return }
                        switchWeek(by: weekShift)
                    }
            )
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(isDarkThemeEnabled ? 0.08 : 0.25), lineWidth: 0.8)
        )
    }

    private func dayTasksPopup(for day: String) -> some View {
        let tasks = weekPlansFor(day: day)
        let theme = dayTheme(for: day)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(day.uppercased())
                        .font(.headline.weight(.black))
                        .foregroundStyle(theme.headerText)
                    Text(dateLabel(for: day))
                        .font(.caption)
                        .foregroundStyle(theme.secondaryText)
                }

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.84)) {
                        selectedCalendarDay = nil
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(theme.secondaryText)
                }
                .buttonStyle(.plain)
            }

            if tasks.isEmpty {
                Text("No tasks for this day")
                    .font(.subheadline)
                    .foregroundStyle(theme.secondaryText)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(tasks) { plan in
                        taskRow(plan, theme: theme)
                    }
                }
            }

            Button {
                selectedCalendarDay = nil
                beginInlineAdd(for: day)
            } label: {
                Label("Add task", systemImage: "plus")
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.borderedProminent)
            .tint(theme.accent)
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(theme.accent.opacity(0.35), lineWidth: 1.1)
        )
        .shadow(color: Color.black.opacity(isDarkThemeEnabled ? 0.35 : 0.16), radius: 20, y: 10)
    }

    private var liquidBackground: some View {
        ZStack {
            LinearGradient(
                colors: isDarkThemeEnabled
                    ? [Color(red: 0.05, green: 0.07, blue: 0.12), Color(red: 0.08, green: 0.1, blue: 0.16)]
                    : [Color(red: 0.93, green: 0.96, blue: 1.0), Color(red: 0.9, green: 0.93, blue: 0.98)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(Color.blue.opacity(isDarkThemeEnabled ? 0.18 : 0.22))
                .frame(width: 260)
                .blur(radius: 40)
                .offset(x: -120, y: -220)

            Circle()
                .fill(Color.cyan.opacity(isDarkThemeEnabled ? 0.12 : 0.16))
                .frame(width: 220)
                .blur(radius: 36)
                .offset(x: 130, y: -140)
        }
    }

    private func dayCard(for day: String, index: Int) -> some View {
        let tasks = weekPlansFor(day: day)
        let theme = dayTheme(for: day)
        let isToday = day == todayDayName

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(day.uppercased())
                    .font(.system(.title3, design: .rounded).weight(.black))
                    .foregroundStyle(theme.headerText)

                Spacer()

                Image(systemName: expandedDay == day ? "chevron.up" : "chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.secondaryText)
            }

            Text(dateLabel(for: day))
                .font(.caption)
                .foregroundStyle(theme.secondaryText)

            if expandedDay == day {
                if tasks.isEmpty {
                    if inlineComposerDay == day {
                        HStack(spacing: 8) {
                            TextField("Type task and press return", text: $inlineTaskText)
                                .textFieldStyle(.roundedBorder)
                                .focused($isInlineTaskFieldFocused)
                                .accessibilityIdentifier("inlineTaskField")
                                .onSubmit {
                                    commitInlineAdd(for: day)
                                }

                            Button("Add") {
                                commitInlineAdd(for: day)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(theme.accent)
                            .accessibilityIdentifier("inlineAddButton")

                            Button("Cancel") {
                                cancelInlineAdd()
                            }
                            .buttonStyle(.bordered)
                        }
                    } else {
                        Button {
                            beginInlineAdd(for: day)
                        } label: {
                            Text("Add a task")
                                .font(.subheadline)
                                .foregroundStyle(theme.secondaryText)
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(tasks) { plan in
                            taskRow(plan, theme: theme)
                        }

                        if inlineComposerDay == day {
                            HStack(spacing: 8) {
                                TextField("Type task and press return", text: $inlineTaskText)
                                    .textFieldStyle(.roundedBorder)
                                    .focused($isInlineTaskFieldFocused)
                                    .accessibilityIdentifier("inlineTaskField")
                                    .onSubmit {
                                        commitInlineAdd(for: day)
                                    }

                                Button("Add") {
                                    commitInlineAdd(for: day)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(theme.accent)
                                .accessibilityIdentifier("inlineAddButton")

                                Button("Cancel") {
                                    cancelInlineAdd()
                                }
                                .buttonStyle(.bordered)
                            }
                        }

                        Button {
                            beginInlineAdd(for: day)
                        } label: {
                            Text("Add a task")
                                .font(.caption)
                                .foregroundStyle(theme.secondaryText)
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 2)
                    }
                }
            } else if !tasks.isEmpty {
                Text("\(tasks.count) task\(tasks.count == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundStyle(theme.secondaryText)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    LinearGradient(
                        colors: [
                            theme.cardBackground.opacity(isToday ? 0.54 : 0.42),
                            theme.cardBackground.opacity(isToday ? 0.3 : 0.22)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(theme.accent.opacity(isToday ? 0.5 : 0.26), lineWidth: isToday ? 1.4 : 1)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(isDarkThemeEnabled ? 0.08 : 0.32), lineWidth: 0.7)
        )
        .shadow(color: theme.accent.opacity(isDarkThemeEnabled ? 0.18 : 0.12), radius: 12, y: 8)
        .opacity(animateCards ? 1 : 0)
        .offset(y: animateCards ? 0 : 20)
        .scaleEffect(animateCards ? 1 : 0.98)
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .onTapGesture {
            guard inlineComposerDay != day else { return }
            withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                expandedDay = expandedDay == day ? nil : day
            }
        }
        .animation(
            .spring(response: 0.65, dampingFraction: 0.86).delay(Double(index) * 0.045),
            value: animateCards
        )
    }

    private func taskRow(_ plan: DayPlan, theme: DayTheme) -> some View {
        HStack(spacing: 8) {
            Button {
                toggleCompletion(for: plan.id)
            } label: {
                Image(systemName: plan.isDone ? "checkmark.square.fill" : "square")
                    .foregroundStyle(plan.isDone ? theme.accent : theme.secondaryText)
            }
            .buttonStyle(.plain)

            Text(plan.focus)
                .font(.subheadline)
                .foregroundStyle(plan.isDone ? theme.secondaryText : theme.bodyText)
                .overlay(alignment: .center) {
                    if plan.isDone {
                        Rectangle()
                            .fill(theme.secondaryText.opacity(0.8))
                            .frame(height: 1)
                    }
                }

            Spacer()

            Button {
                togglePin(for: plan.id)
            } label: {
                Image(systemName: plan.isPinned ? "pin.fill" : "pin")
                    .foregroundStyle(plan.isPinned ? theme.accent : theme.secondaryText)
            }
            .buttonStyle(.plain)

            Button {
                startEditing(plan)
            } label: {
                Image(systemName: "pencil")
                    .foregroundStyle(theme.secondaryText)
            }
            .buttonStyle(.plain)
        }
        .contentShape(Rectangle())
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                deletePlan(id: plan.id)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    private var planForm: some View {
        NavigationView {
            Form {
                Section("Day") {
                    Picker("Day", selection: $formDay) {
                        ForEach(orderedDays, id: \.self) { day in
                            Text(day).tag(day)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section("Task") {
                    TextField("What needs to get done?", text: $formFocus)
                }
            }
            .navigationTitle(isEditing ? "Edit Task" : "New Task")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        resetForm()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Save" : "Create") {
                        savePlan()
                    }
                    .disabled(formFocus.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var settingsSheet: some View {
        NavigationView {
            Form {
                Section("Account") {
                    HStack(spacing: 12) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.title)
                            .foregroundStyle(.blue)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(profileName)
                                .font(.headline)
                            Text(profileEmail)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    HStack {
                        Text("Provider")
                        Spacer()
                        Text(authProvider)
                            .foregroundStyle(.secondary)
                    }

                    Button("Log Out", role: .destructive) {
                        isLoggedIn = false
                        authMode = .signIn
                        authPasswordInput = ""
                        authErrorMessage = ""
                        showingSettings = false
                    }
                }

                Section("Preferences") {
                    Toggle("Dark Theme", isOn: $isDarkThemeEnabled)
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        showingSettings = false
                    }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .preferredColorScheme(isDarkThemeEnabled ? .dark : .light)
    }

    private func weekPlansFor(day: String) -> [DayPlan] {
        weekPlans.filter { $0.day == day }
    }

    private func isDayFinished(_ day: String) -> Bool {
        let tasks = weekPlansFor(day: day)
        return !tasks.isEmpty && tasks.allSatisfy(\.isDone)
    }

    private func shortDayLabel(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: date).uppercased()
    }

    private func dayOfMonth(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }

    private func dateForDay(_ day: String) -> Date {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let base = calendar.date(byAdding: .day, value: selectedWeekOffset * 7, to: today) ?? today

        guard
            let todayIndex = allDays.firstIndex(of: todayDayName),
            let targetIndex = allDays.firstIndex(of: day)
        else {
            return base
        }

        let delta = (targetIndex - todayIndex + 7) % 7
        return calendar.date(byAdding: .day, value: delta, to: base) ?? base
    }

    private func dayName(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        return formatter.string(from: date)
    }

    private func startOfWeek(for date: Date) -> Date {
        var calendar = Calendar.current
        calendar.firstWeekday = 1
        let comps = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return calendar.date(from: comps) ?? date
    }

    private func weekOffset(for date: Date) -> Int {
        let calendar = Calendar.current
        let base = startOfWeek(for: Date())
        let target = startOfWeek(for: date)
        let diffDays = calendar.dateComponents([.day], from: base, to: target).day ?? 0
        return diffDays / 7
    }

    private func dateLabel(for day: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM d, yyyy"
        return formatter.string(from: dateForDay(day))
    }

    private func handleEmailPhoneAuth() {
        let contact = authContactInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let password = authPasswordInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let fullName = authNameInput.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !contact.isEmpty else {
            authErrorMessage = "Enter email or phone."
            return
        }
        guard !password.isEmpty else {
            authErrorMessage = "Enter password."
            return
        }
        if authMode == .signUp && fullName.isEmpty {
            authErrorMessage = "Enter full name."
            return
        }

        authErrorMessage = ""
        let resolvedName: String
        if authMode == .signUp {
            resolvedName = fullName
        } else {
            resolvedName = profileName.isEmpty ? "Task Tide User" : profileName
        }
        completeAuth(name: resolvedName, contact: contact, provider: "Email / Phone")
    }

    private func handleGoogleSignIn() {
        let contact = authContactInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let fallbackContact = contact.isEmpty ? "google.user@weekflow.app" : contact
        let name = authNameInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Google User" : authNameInput.trimmingCharacters(in: .whitespacesAndNewlines)
        completeAuth(name: name, contact: fallbackContact, provider: "Google")
    }

    private func handleAppleSignIn(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            if let credential = authorization.credential as? ASAuthorizationAppleIDCredential {
                let first = credential.fullName?.givenName ?? ""
                let last = credential.fullName?.familyName ?? ""
                let merged = "\(first) \(last)".trimmingCharacters(in: .whitespacesAndNewlines)
                let name = merged.isEmpty ? "Apple User" : merged
                let contact = credential.email ?? authContactInput.trimmingCharacters(in: .whitespacesAndNewlines)
                let resolvedContact = contact.isEmpty ? "apple.user@weekflow.app" : contact
                completeAuth(name: name, contact: resolvedContact, provider: "Apple")
            } else {
                authErrorMessage = "Unable to read Apple credentials."
            }
        case .failure:
            authErrorMessage = "Apple sign-in was cancelled or failed."
        }
    }

    private func completeAuth(name: String, contact: String, provider: String) {
        profileName = name
        profileEmail = contact
        authProvider = provider
        isLoggedIn = true
        authErrorMessage = ""
        authPasswordInput = ""
    }

    private func dayTheme(for day: String) -> DayTheme {
        let lightFallback = DayTheme(
            cardBackground: Color(red: 0.93, green: 0.95, blue: 0.98),
            accent: Color(red: 0.24, green: 0.39, blue: 0.72),
            headerText: Color(red: 0.12, green: 0.16, blue: 0.25),
            bodyText: Color(red: 0.2, green: 0.23, blue: 0.31),
            secondaryText: Color(red: 0.36, green: 0.4, blue: 0.5)
        )

        let darkFallback = DayTheme(
            cardBackground: Color(red: 0.16, green: 0.16, blue: 0.18),
            accent: Color(red: 0.45, green: 0.61, blue: 0.98),
            headerText: Color(red: 0.93, green: 0.94, blue: 0.98),
            bodyText: Color(red: 0.86, green: 0.88, blue: 0.93),
            secondaryText: Color(red: 0.62, green: 0.65, blue: 0.74)
        )

        guard let index = themeDays.firstIndex(of: day) else {
            return isDarkThemeEnabled ? darkFallback : lightFallback
        }

        let lightThemes: [DayTheme] = [
            DayTheme(cardBackground: Color(red: 0.93, green: 0.95, blue: 0.99), accent: Color(red: 0.2, green: 0.37, blue: 0.78), headerText: Color(red: 0.09, green: 0.15, blue: 0.29), bodyText: Color(red: 0.15, green: 0.19, blue: 0.29), secondaryText: Color(red: 0.3, green: 0.38, blue: 0.53)),
            DayTheme(cardBackground: Color(red: 0.92, green: 0.97, blue: 0.97), accent: Color(red: 0.08, green: 0.52, blue: 0.52), headerText: Color(red: 0.06, green: 0.23, blue: 0.23), bodyText: Color(red: 0.11, green: 0.28, blue: 0.28), secondaryText: Color(red: 0.25, green: 0.43, blue: 0.43)),
            DayTheme(cardBackground: Color(red: 0.95, green: 0.95, blue: 0.99), accent: Color(red: 0.41, green: 0.29, blue: 0.79), headerText: Color(red: 0.17, green: 0.11, blue: 0.34), bodyText: Color(red: 0.24, green: 0.17, blue: 0.43), secondaryText: Color(red: 0.4, green: 0.34, blue: 0.56)),
            DayTheme(cardBackground: Color(red: 0.99, green: 0.95, blue: 0.9), accent: Color(red: 0.8, green: 0.45, blue: 0.08), headerText: Color(red: 0.35, green: 0.19, blue: 0.04), bodyText: Color(red: 0.42, green: 0.24, blue: 0.07), secondaryText: Color(red: 0.55, green: 0.36, blue: 0.16)),
            DayTheme(cardBackground: Color(red: 0.93, green: 0.95, blue: 0.9), accent: Color(red: 0.33, green: 0.53, blue: 0.16), headerText: Color(red: 0.15, green: 0.24, blue: 0.08), bodyText: Color(red: 0.21, green: 0.3, blue: 0.12), secondaryText: Color(red: 0.36, green: 0.45, blue: 0.24)),
            DayTheme(cardBackground: Color(red: 0.98, green: 0.93, blue: 0.91), accent: Color(red: 0.75, green: 0.28, blue: 0.22), headerText: Color(red: 0.32, green: 0.11, blue: 0.08), bodyText: Color(red: 0.41, green: 0.16, blue: 0.11), secondaryText: Color(red: 0.55, green: 0.27, blue: 0.21)),
            DayTheme(cardBackground: Color(red: 0.92, green: 0.93, blue: 0.96), accent: Color(red: 0.24, green: 0.31, blue: 0.62), headerText: Color(red: 0.11, green: 0.14, blue: 0.29), bodyText: Color(red: 0.17, green: 0.2, blue: 0.36), secondaryText: Color(red: 0.31, green: 0.36, blue: 0.52))
        ]

        let darkThemes: [DayTheme] = [
            DayTheme(cardBackground: Color(red: 0.14, green: 0.18, blue: 0.27), accent: Color(red: 0.48, green: 0.66, blue: 1.0), headerText: Color(red: 0.91, green: 0.95, blue: 1.0), bodyText: Color(red: 0.84, green: 0.89, blue: 0.98), secondaryText: Color(red: 0.62, green: 0.7, blue: 0.87)),
            DayTheme(cardBackground: Color(red: 0.13, green: 0.22, blue: 0.22), accent: Color(red: 0.35, green: 0.86, blue: 0.78), headerText: Color(red: 0.89, green: 0.98, blue: 0.96), bodyText: Color(red: 0.79, green: 0.91, blue: 0.89), secondaryText: Color(red: 0.57, green: 0.76, blue: 0.73)),
            DayTheme(cardBackground: Color(red: 0.19, green: 0.14, blue: 0.29), accent: Color(red: 0.76, green: 0.55, blue: 1.0), headerText: Color(red: 0.95, green: 0.9, blue: 1.0), bodyText: Color(red: 0.88, green: 0.81, blue: 0.98), secondaryText: Color(red: 0.71, green: 0.62, blue: 0.86)),
            DayTheme(cardBackground: Color(red: 0.27, green: 0.2, blue: 0.14), accent: Color(red: 1.0, green: 0.72, blue: 0.33), headerText: Color(red: 1.0, green: 0.93, blue: 0.82), bodyText: Color(red: 0.96, green: 0.85, blue: 0.69), secondaryText: Color(red: 0.82, green: 0.68, blue: 0.5)),
            DayTheme(cardBackground: Color(red: 0.17, green: 0.23, blue: 0.14), accent: Color(red: 0.64, green: 0.86, blue: 0.4), headerText: Color(red: 0.91, green: 0.98, blue: 0.86), bodyText: Color(red: 0.84, green: 0.93, blue: 0.76), secondaryText: Color(red: 0.67, green: 0.78, blue: 0.55)),
            DayTheme(cardBackground: Color(red: 0.25, green: 0.16, blue: 0.16), accent: Color(red: 1.0, green: 0.53, blue: 0.47), headerText: Color(red: 1.0, green: 0.89, blue: 0.89), bodyText: Color(red: 0.98, green: 0.8, blue: 0.8), secondaryText: Color(red: 0.84, green: 0.64, blue: 0.64)),
            DayTheme(cardBackground: Color(red: 0.15, green: 0.17, blue: 0.24), accent: Color(red: 0.58, green: 0.67, blue: 1.0), headerText: Color(red: 0.91, green: 0.93, blue: 0.99), bodyText: Color(red: 0.83, green: 0.87, blue: 0.96), secondaryText: Color(red: 0.64, green: 0.68, blue: 0.82))
        ]

        return isDarkThemeEnabled ? darkThemes[index] : lightThemes[index]
    }

    private func toggleCompletion(for id: UUID) {
        guard let index = weekPlans.firstIndex(where: { $0.id == id }) else { return }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.72)) {
            weekPlans[index].isDone.toggle()
            if weekPlans[index].isDone && !weekPlans[index].isPinned {
                weekPlans.remove(at: index)
            }
        }
    }

    private func togglePin(for id: UUID) {
        guard let index = weekPlans.firstIndex(where: { $0.id == id }) else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            weekPlans[index].isPinned.toggle()
            let toggled = weekPlans[index]
            applyPinAcrossWeeks(for: toggled.day, focus: toggled.focus, isPinned: toggled.isPinned)
        }
    }

    private func switchWeek(by delta: Int) {
        selectWeek(selectedWeekOffset + delta)
    }

    private func selectWeek(_ targetOffset: Int) {
        plansByWeekOffset[selectedWeekOffset] = weekPlans
        let pinnedMap = pinnedTasksMap()
        selectedWeekOffset = targetOffset
        var targetWeekPlans = plansByWeekOffset[selectedWeekOffset] ?? []
        applyPinnedTemplates(to: &targetWeekPlans, pinnedMap: pinnedMap)
        plansByWeekOffset[selectedWeekOffset] = targetWeekPlans
        weekPlans = targetWeekPlans
        expandedDay = nil
        inlineComposerDay = nil
        inlineTaskText = ""
        isInlineTaskFieldFocused = false
    }

    private func beginInlineAdd(for day: String) {
        let targetDay = orderedDays.contains(day) ? day : "Sunday"
        withAnimation(.spring(response: 0.3, dampingFraction: 0.84)) {
            selectedCalendarDay = nil
            expandedDay = targetDay
            inlineComposerDay = targetDay
            inlineTaskText = ""
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            isInlineTaskFieldFocused = true
        }
    }

    private func cancelInlineAdd() {
        inlineComposerDay = nil
        inlineTaskText = ""
        isInlineTaskFieldFocused = false
    }

    private func commitInlineAdd(for day: String) {
        let trimmed = inlineTaskText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
            weekPlans.append(DayPlan(day: day, focus: trimmed, isDone: false))
        }
        cancelInlineAdd()
    }

    private func startEditing(_ plan: DayPlan) {
        editingPlanID = plan.id
        formDay = plan.day
        formFocus = plan.focus
        showingForm = true
    }

    private func savePlan() {
        let trimmedFocus = formFocus.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedFocus.isEmpty else { return }

        if let editingPlanID,
           let index = weekPlans.firstIndex(where: { $0.id == editingPlanID }) {
            withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                weekPlans[index] = DayPlan(
                    id: editingPlanID,
                    day: formDay,
                    focus: trimmedFocus,
                    isDone: weekPlans[index].isDone,
                    isPinned: weekPlans[index].isPinned
                )
            }
        } else {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                weekPlans.append(DayPlan(day: formDay, focus: trimmedFocus, isDone: false))
            }
        }

        resetForm()
    }

    private func deletePlan(id: UUID) {
        withAnimation(.easeInOut(duration: 0.24)) {
            weekPlans.removeAll { $0.id == id }
        }
    }

    private func resetForm() {
        showingForm = false
        editingPlanID = nil
        formDay = "Sunday"
        formFocus = ""
    }

    private func pinnedTasksMap() -> [String: Set<String>] {
        var map: [String: Set<String>] = [:]

        for plan in weekPlans where plan.isPinned {
            map[plan.day, default: []].insert(plan.focus)
        }

        for plans in plansByWeekOffset.values {
            for plan in plans where plan.isPinned {
                map[plan.day, default: []].insert(plan.focus)
            }
        }

        return map
    }

    private func applyPinnedTemplates(to plans: inout [DayPlan], pinnedMap: [String: Set<String>]) {
        for (day, focuses) in pinnedMap {
            for focus in focuses {
                let exists = plans.contains { $0.day == day && $0.focus == focus }
                if !exists {
                    plans.append(DayPlan(day: day, focus: focus, isDone: false, isPinned: true))
                } else {
                    if let idx = plans.firstIndex(where: { $0.day == day && $0.focus == focus }) {
                        plans[idx].isPinned = true
                    }
                }
            }
        }
    }

    private func applyPinAcrossWeeks(for day: String, focus: String, isPinned: Bool) {
        for key in plansByWeekOffset.keys {
            var plans = plansByWeekOffset[key] ?? []

            if let idx = plans.firstIndex(where: { $0.day == day && $0.focus == focus }) {
                plans[idx].isPinned = isPinned
            } else if isPinned {
                plans.append(DayPlan(day: day, focus: focus, isDone: false, isPinned: true))
            }

            plansByWeekOffset[key] = plans
        }
    }
}

#Preview {
    ContentView()
}
