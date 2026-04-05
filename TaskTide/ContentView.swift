//
//  TaskTide App
//  ContentView.swift
//  TaskTide
//
//  Created by MACBOOK on 26/03/2026.
//

import AuthenticationServices
import SwiftUI
import UniformTypeIdentifiers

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

struct PlannerPalette {
    let backgroundTop: Color
    let backgroundBottom: Color
    let mist: Color
    let glow: Color
    let surface: Color
    let elevatedSurface: Color
    let border: Color
    let primaryText: Color
    let secondaryText: Color
    let tertiaryText: Color
    let tint: Color
}

private struct SwipeToDeleteRow<Content: View>: View {
    let onDelete: () -> Void
    let content: Content

    @State private var settledOffset: CGFloat = 0
    @State private var dragOffset: CGFloat = 0

    private let revealWidth: CGFloat = 92

    init(onDelete: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.onDelete = onDelete
        self.content = content()
    }

    private var currentOffset: CGFloat {
        min(max(settledOffset + dragOffset, -revealWidth), 0)
    }

    var body: some View {
        ZStack(alignment: .trailing) {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.red.opacity(0.9))
                .overlay(alignment: .trailing) {
                    Button(role: .destructive) {
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.88)) {
                            settledOffset = 0
                            dragOffset = 0
                        }
                        onDelete()
                    } label: {
                        Label("Delete", systemImage: "trash")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: revealWidth)
                            .frame(maxHeight: .infinity)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("swipeDeleteButton")
                }
                .opacity(currentOffset == 0 ? 0 : 1)

            content
                .offset(x: currentOffset)
                .simultaneousGesture(swipeGesture)
        }
        .clipped()
    }

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 12, coordinateSpace: .local)
            .onChanged { value in
                guard abs(value.translation.width) > abs(value.translation.height) else { return }

                let proposedOffset = settledOffset + value.translation.width
                dragOffset = min(max(proposedOffset, -revealWidth), 0) - settledOffset
            }
            .onEnded { value in
                guard abs(value.translation.width) > abs(value.translation.height) else {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.88)) {
                        dragOffset = 0
                    }
                    return
                }

                let predictedOffset = min(max(settledOffset + value.predictedEndTranslation.width, -revealWidth), 0)
                let shouldRevealDelete = predictedOffset < (-revealWidth * 0.55) || currentOffset < (-revealWidth * 0.5)

                withAnimation(.spring(response: 0.24, dampingFraction: 0.88)) {
                    settledOffset = shouldRevealDelete ? -revealWidth : 0
                    dragOffset = 0
                }
            }
    }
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
    @State private var profileEmail = "alex@tasktide.app"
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
    @State private var isOverviewExpanded = false
    @State private var isCalendarExpanded = false
    @State private var draggedPlanID: UUID?
    @State private var dropTargetDay: String?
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

    private var palette: PlannerPalette {
        if isDarkThemeEnabled {
            return PlannerPalette(
                backgroundTop: Color(red: 0.05, green: 0.07, blue: 0.12),
                backgroundBottom: Color(red: 0.09, green: 0.12, blue: 0.2),
                mist: Color(red: 0.27, green: 0.45, blue: 0.92).opacity(0.18),
                glow: Color(red: 0.18, green: 0.76, blue: 0.81).opacity(0.12),
                surface: Color.white.opacity(0.08),
                elevatedSurface: Color.white.opacity(0.12),
                border: Color.white.opacity(0.1),
                primaryText: Color.white,
                secondaryText: Color(red: 0.78, green: 0.82, blue: 0.91),
                tertiaryText: Color(red: 0.63, green: 0.67, blue: 0.78),
                tint: Color(red: 0.51, green: 0.68, blue: 1.0)
            )
        }

        return PlannerPalette(
            backgroundTop: Color(red: 0.97, green: 0.98, blue: 1.0),
            backgroundBottom: Color(red: 0.92, green: 0.95, blue: 0.99),
            mist: Color(red: 0.37, green: 0.6, blue: 0.98).opacity(0.16),
            glow: Color(red: 0.06, green: 0.72, blue: 0.66).opacity(0.12),
            surface: Color.white.opacity(0.76),
            elevatedSurface: Color.white.opacity(0.9),
            border: Color.white.opacity(0.82),
            primaryText: Color(red: 0.09, green: 0.12, blue: 0.19),
            secondaryText: Color(red: 0.25, green: 0.31, blue: 0.42),
            tertiaryText: Color(red: 0.45, green: 0.52, blue: 0.63),
            tint: Color(red: 0.16, green: 0.38, blue: 0.84)
        )
    }

    private var weekSummary: (done: Int, total: Int, remaining: Int) {
        let total = weekPlans.count
        let done = weekPlans.filter(\.isDone).count
        return (done, total, max(total - done, 0))
    }

    private var completedDaysCount: Int {
        orderedDays.filter(isDayFinished).count
    }

    private var plannerHeadline: String {
        if weekSummary.remaining == 0 && weekSummary.total > 0 {
            return "Everything for this week is on track."
        }
        if let selectedCalendarDay {
            return "\(selectedCalendarDay) is ready for focus."
        }
        return "A calmer plan for the week ahead."
    }

    private var weekProgressValue: Double {
        guard weekSummary.total > 0 else { return 0 }
        return Double(weekSummary.done) / Double(weekSummary.total)
    }

    private var brandTitleText: some View {
        HStack(spacing: 8) {
            Image(systemName: "checklist.checked")
                .font(.title3.weight(.semibold))
                .foregroundStyle(palette.tint)

            Text("Task Tide")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(palette.primaryText)
        }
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

                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 18) {
                        plannerOverviewCard
                        weekCalendarHeader

                        Text("Daily plan")
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(palette.primaryText)
                            .padding(.horizontal, 4)

                        ForEach(Array(displayDays.enumerated()), id: \.element) { index, day in
                            dayCard(for: day, index: index)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 110)
                }

                if let selectedCalendarDay {
                    Color.black.opacity(isDarkThemeEnabled ? 0.3 : 0.18)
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
                        Label("New task", systemImage: "plus")
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 20)
                            .frame(height: 56)
                            .background(
                                LinearGradient(
                                    colors: [palette.tint, palette.tint.opacity(0.82)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ),
                                in: Capsule()
                            )
                    }
                    .accessibilityLabel("Add Task")
                    .accessibilityIdentifier("addTaskFAB")
                    .shadow(color: palette.tint.opacity(isDarkThemeEnabled ? 0.32 : 0.24), radius: 14, y: 8)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 6)
                .background(.clear)
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    brandTitleText
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(palette.primaryText)
                            .frame(width: 44, height: 44)
                            .background(.ultraThinMaterial, in: Circle())
                    }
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

    private var plannerOverviewCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("This week")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.tertiaryText)

                    Text(isOverviewExpanded ? plannerHeadline : "Tap to show weekly summary")
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .foregroundStyle(palette.primaryText)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                        isOverviewExpanded.toggle()
                    }
                }

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                        isOverviewExpanded.toggle()
                    }
                } label: {
                    Image(systemName: isOverviewExpanded ? "chevron.up.circle.fill" : "chevron.down.circle.fill")
                        .font(.title3)
                        .foregroundStyle(palette.tint)
                }
                .buttonStyle(.plain)
            }

            if isOverviewExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Use clear priorities, generous spacing, and quick daily check-ins to keep your plan easy to scan.")
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("\(weekSummary.done) of \(max(weekSummary.total, 1)) tasks complete")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(palette.secondaryText)

                        Spacer()

                        Text(weekSummary.total == 0 ? "Start with one task" : "\(weekSummary.remaining) left")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(palette.tertiaryText)
                    }

                    ProgressView(value: weekProgressValue)
                        .progressViewStyle(.linear)
                        .tint(palette.tint)
                }

                HStack(spacing: 10) {
                    overviewMetric(title: "Remaining", value: "\(weekSummary.remaining)")
                    overviewMetric(title: "Finished", value: "\(weekSummary.done)")
                    overviewMetric(title: "Clear days", value: "\(completedDaysCount)")
                }
            }
        }
        .padding(20)
        .background(cardSurface(cornerRadius: 28))
        .overlay(cardBorder(cornerRadius: 28))
    }

    private func overviewMetric(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(value)
                .font(.title3.weight(.bold))
                .foregroundStyle(palette.primaryText)

            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.tertiaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 14)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(palette.elevatedSurface)
        )
    }

    private var authView: some View {
        NavigationView {
            ZStack {
                liquidBackground
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Image(systemName: "calendar.badge.clock")
                                    .font(.title2.weight(.semibold))
                                    .foregroundStyle(palette.tint)
                                    .frame(width: 52, height: 52)
                                    .background(palette.elevatedSurface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                                Spacer()
                            }

                            Text("Build a week you can actually follow.")
                                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                                .foregroundStyle(palette.primaryText)

                            Text("Task Tide keeps your plan readable, focused, and easy to update from one day to the next.")
                                .font(.body)
                                .foregroundStyle(palette.secondaryText)
                        }

                        VStack(alignment: .leading, spacing: 18) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(authMode == .signIn ? "Welcome back" : "Create your account")
                                    .font(.title3.weight(.bold))
                                    .foregroundStyle(palette.primaryText)

                                Text(authMode == .signIn ? "Sign in to continue planning your week." : "Set up your profile and start building your routine.")
                                    .font(.subheadline)
                                    .foregroundStyle(palette.secondaryText)
                            }

                            VStack(spacing: 14) {
                                if authMode == .signUp {
                                    authField(title: "Full name") {
                                        TextField("Alex Morgan", text: $authNameInput)
                                            .textContentType(.name)
                                            .textFieldStyle(.plain)
                                    }
                                }

                                authField(title: "Email or phone") {
                                    TextField("name@example.com", text: $authContactInput)
                                        .textContentType(.username)
                                        .keyboardType(.emailAddress)
                                        .autocapitalization(.none)
                                        .textFieldStyle(.plain)
                                        .focused($isAuthFieldFocused)
                                }

                                authField(title: "Password") {
                                    SecureField("Enter password", text: $authPasswordInput)
                                        .textContentType(.password)
                                        .textFieldStyle(.plain)
                                }
                            }

                            if !authErrorMessage.isEmpty {
                                Text(authErrorMessage)
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.red)
                            }

                            Button(authMode == .signIn ? "Sign In" : "Create Account") {
                                handleEmailPhoneAuth()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(palette.tint)
                            .frame(maxWidth: .infinity, minHeight: 50)

                            VStack(spacing: 12) {
                                SignInWithAppleButton(.signIn) { request in
                                    request.requestedScopes = [.fullName, .email]
                                } onCompletion: { result in
                                    handleAppleSignIn(result)
                                }
                                .signInWithAppleButtonStyle(isDarkThemeEnabled ? .white : .black)
                                .frame(height: 50)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                                Button {
                                    handleGoogleSignIn()
                                } label: {
                                    Label("Continue with Google", systemImage: "globe")
                                        .font(.headline.weight(.semibold))
                                        .frame(maxWidth: .infinity, minHeight: 50)
                                }
                                .buttonStyle(.bordered)
                            }

                            Button(authMode == .signIn ? "Need an account? Sign Up" : "Already have an account? Sign In") {
                                authMode = authMode == .signIn ? .signUp : .signIn
                                authErrorMessage = ""
                            }
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(palette.tint)
                            .frame(maxWidth: .infinity)
                        }
                        .padding(20)
                        .background(cardSurface(cornerRadius: 28))
                        .overlay(cardBorder(cornerRadius: 28))
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Account")
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func authField<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(palette.tertiaryText)

            content()
                .padding(.horizontal, 14)
                .frame(height: 50)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(palette.elevatedSurface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(palette.border, lineWidth: 1)
                )
        }
    }

    private var weekCalendarHeader: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(monthTitleText)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(palette.primaryText)
                        .accessibilityIdentifier("monthTitle")

                    Text(isCalendarExpanded ? "Tap a date or swipe to move between weeks." : "Tap to show this month's dates.")
                        .font(.footnote)
                        .foregroundStyle(palette.secondaryText)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                        isCalendarExpanded.toggle()
                    }
                }

                Spacer()

                if isCalendarExpanded {
                    HStack(spacing: 10) {
                        Button("Today") {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.84)) {
                                selectWeek(0)
                                selectedCalendarDay = todayDayName
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(palette.tint)
                        .controlSize(.regular)

                        Button {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                                isCalendarExpanded.toggle()
                            }
                        } label: {
                            Image(systemName: "chevron.up.circle.fill")
                                .font(.title3)
                                .foregroundStyle(palette.tint)
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    Button {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                            isCalendarExpanded.toggle()
                        }
                    } label: {
                        Image(systemName: "chevron.down.circle.fill")
                            .font(.title3)
                            .foregroundStyle(palette.tint)
                    }
                    .buttonStyle(.plain)
                }
            }

            if isCalendarExpanded {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 10) {
                        ForEach(stripDates, id: \.self) { date in
                            let day = dayName(from: date)
                            let isCurrentDay = Calendar.current.isDate(date, inSameDayAs: Date())
                            let isInSelectedWeek = weekOffset(for: date) == selectedWeekOffset
                            let isActiveDay = isInSelectedWeek && (selectedCalendarDay == day || (selectedCalendarDay == nil && isCurrentDay))

                            Button {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.84)) {
                                    selectWeek(weekOffset(for: date))
                                    selectedCalendarDay = day
                                }
                            } label: {
                                VStack(spacing: 6) {
                                    Text(shortDayLabel(from: date))
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(isActiveDay ? .white.opacity(0.82) : palette.tertiaryText)

                                    Text(dayOfMonth(from: date))
                                        .font(.headline.weight(.semibold))
                                        .foregroundStyle(isActiveDay ? .white : palette.primaryText)
                                }
                                .frame(width: 52, height: 68)
                                .background(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(isActiveDay ? palette.tint : palette.elevatedSurface)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .stroke(isCurrentDay && !isActiveDay ? palette.tint.opacity(0.45) : palette.border, lineWidth: isCurrentDay && !isActiveDay ? 1.4 : 1)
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
        }
        .padding(18)
        .background(cardSurface(cornerRadius: 26))
        .overlay(cardBorder(cornerRadius: 26))
    }

    private func dayTasksPopup(for day: String) -> some View {
        let tasks = weekPlansFor(day: day)
        let theme = dayTheme(for: day)

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(day.uppercased())
                        .font(.headline.weight(.black))
                        .foregroundStyle(theme.headerText)

                    Text(dateLabel(for: day))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(theme.secondaryText)
                }

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.84)) {
                        selectedCalendarDay = nil
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.body.weight(.bold))
                        .foregroundStyle(theme.secondaryText)
                        .frame(width: 40, height: 40)
                        .background(theme.cardBackground.opacity(0.8), in: Circle())
                }
                .buttonStyle(.plain)
            }

            if tasks.isEmpty {
                Text("No tasks for this day")
                    .font(.subheadline)
                    .foregroundStyle(theme.secondaryText)
            } else {
                VStack(alignment: .leading, spacing: 10) {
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
                    .font(.headline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.borderedProminent)
            .tint(theme.accent)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(theme.cardBackground.opacity(isDarkThemeEnabled ? 0.28 : 0.42))
                }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(theme.accent.opacity(0.25), lineWidth: 1.2)
        )
        .shadow(color: Color.black.opacity(isDarkThemeEnabled ? 0.38 : 0.12), radius: 24, y: 12)
    }

    private var liquidBackground: some View {
        ZStack {
            LinearGradient(
                colors: [palette.backgroundTop, palette.backgroundBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(palette.mist)
                .frame(width: 340, height: 340)
                .blur(radius: 70)
                .offset(x: -150, y: -250)

            Circle()
                .fill(palette.glow)
                .frame(width: 280, height: 280)
                .blur(radius: 62)
                .offset(x: 160, y: -120)

            Circle()
                .fill(palette.tint.opacity(isDarkThemeEnabled ? 0.09 : 0.06))
                .frame(width: 360, height: 360)
                .blur(radius: 90)
                .offset(x: 120, y: 260)
        }
    }

    private func dayCard(for day: String, index: Int) -> some View {
        let tasks = weekPlansFor(day: day)
        let theme = dayTheme(for: day)
        let isToday = day == todayDayName
        let completedCount = tasks.filter(\.isDone).count
        let isDropTarget = dropTargetDay == day

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(day.uppercased())
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(theme.headerText)

                        if isToday {
                            Text("TODAY")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(theme.accent)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(theme.accent.opacity(0.12), in: Capsule())
                        }
                    }

                    Text(dateLabel(for: day))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(theme.secondaryText)
                }

                Spacer(minLength: 0)

                VStack(alignment: .trailing, spacing: 8) {
                    Text(tasks.isEmpty ? "No tasks" : "\(completedCount)/\(tasks.count) done")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.secondaryText)

                    Image(systemName: expandedDay == day ? "chevron.up.circle.fill" : "chevron.down.circle.fill")
                        .font(.title3)
                        .foregroundStyle(theme.accent.opacity(0.9))
                }
            }

            if !tasks.isEmpty {
                ProgressView(value: tasks.isEmpty ? 0 : Double(completedCount), total: Double(max(tasks.count, 1)))
                    .progressViewStyle(.linear)
                    .tint(theme.accent)
            }

            if expandedDay == day {
                expandedDayContent(for: day, tasks: tasks, theme: theme)
            } else {
                collapsedDayPreview(tasks: tasks, theme: theme)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(theme.cardBackground.opacity(isToday ? 0.52 : 0.38))
                }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(
                    isDropTarget ? theme.accent.opacity(0.8) : theme.accent.opacity(isToday ? 0.35 : 0.18),
                    lineWidth: isDropTarget ? 2.2 : (isToday ? 1.4 : 1)
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(isDarkThemeEnabled ? 0.06 : 0.3), lineWidth: 0.8)
        )
        .shadow(color: theme.accent.opacity(isDarkThemeEnabled ? 0.16 : 0.1), radius: 16, y: 10)
        .opacity(animateCards ? 1 : 0)
        .offset(y: animateCards ? 0 : 20)
        .scaleEffect(animateCards ? 1 : 0.985)
        .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .onTapGesture {
            guard inlineComposerDay != day else { return }
            withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                expandedDay = expandedDay == day ? nil : day
            }
        }
        .onDrop(of: [UTType.text], isTargeted: dropTargetBinding(for: day)) { _ in
            handleDrop(on: day)
        }
        .animation(
            .spring(response: 0.65, dampingFraction: 0.86).delay(Double(index) * 0.045),
            value: animateCards
        )
    }

    private func collapsedDayPreview(tasks: [DayPlan], theme: DayTheme) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if tasks.isEmpty {
                Text("No tasks planned yet. Tap to add something simple and keep this day lightweight.")
                    .font(.subheadline)
                    .foregroundStyle(theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(Array(tasks.prefix(2))) { plan in
                    previewRow(for: plan, theme: theme)
                }

                if tasks.count > 2 {
                    Text("+\(tasks.count - 2) more")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.secondaryText)
                        .padding(.top, 2)
                }
            }
        }
    }

    private func previewRow(for plan: DayPlan, theme: DayTheme) -> some View {
        HStack(spacing: 10) {
            Circle()
                .fill(plan.isDone ? theme.accent : theme.secondaryText.opacity(0.35))
                .frame(width: 8, height: 8)

            Text(plan.focus)
                .font(.subheadline)
                .foregroundStyle(plan.isDone ? theme.secondaryText : theme.bodyText)
                .lineLimit(1)

            Spacer(minLength: 0)

            if plan.isPinned {
                Image(systemName: "pin.fill")
                    .font(.caption)
                    .foregroundStyle(theme.accent)
            }
        }
    }

    private func expandedDayContent(for day: String, tasks: [DayPlan], theme: DayTheme) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if tasks.isEmpty {
                inlineComposer(for: day, theme: theme)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(tasks) { plan in
                        taskRow(plan, theme: theme)
                    }
                }

                if inlineComposerDay == day {
                    inlineComposer(for: day, theme: theme)
                }
            }

            if !tasks.isEmpty && inlineComposerDay != day {
                Button {
                    beginInlineAdd(for: day)
                } label: {
                    Label("Add task", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 46)
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.accent)
            }
        }
    }

    private func inlineComposer(for day: String, theme: DayTheme) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("New task")
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.secondaryText)

            TextField("Type task and press return", text: $inlineTaskText)
                .textFieldStyle(.plain)
                .padding(.horizontal, 14)
                .frame(minHeight: 46)
                .submitLabel(.done)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.white.opacity(isDarkThemeEnabled ? 0.06 : 0.58))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(theme.accent.opacity(0.18), lineWidth: 1)
                )
                .focused($isInlineTaskFieldFocused)
                .accessibilityIdentifier("inlineTaskField")
                .onSubmit {
                    commitInlineAdd(for: day)
                }

            HStack(spacing: 10) {
                Button("Add") {
                    commitInlineAdd(for: day)
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.accent)
                .frame(maxWidth: .infinity, minHeight: 44)
                .accessibilityIdentifier("inlineAddButton")

                Button("Cancel") {
                    cancelInlineAdd()
                }
                .buttonStyle(.bordered)
                .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white.opacity(isDarkThemeEnabled ? 0.05 : 0.42))
        )
    }

    private func taskRow(_ plan: DayPlan, theme: DayTheme) -> some View {
        SwipeToDeleteRow {
            deletePlan(id: plan.id)
        } content: {
            HStack(spacing: 12) {
                Button {
                    toggleCompletion(for: plan.id)
                } label: {
                    Image(systemName: plan.isDone ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(plan.isDone ? theme.accent : theme.secondaryText)
                        .frame(width: 44, height: 44)
                        .background(Color.white.opacity(isDarkThemeEnabled ? 0.04 : 0.5), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 4) {
                    Text(plan.focus)
                        .font(.subheadline)
                        .foregroundStyle(plan.isDone ? theme.secondaryText : theme.bodyText)
                        .overlay(alignment: .center) {
                            if plan.isDone {
                                Rectangle()
                                    .fill(theme.secondaryText.opacity(0.75))
                                    .frame(height: 1)
                            }
                        }

                    if plan.isPinned {
                        Text("Pinned to future weeks")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(theme.accent)
                    }
                }

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    iconActionButton(systemName: plan.isPinned ? "pin.fill" : "pin", tint: plan.isPinned ? theme.accent : theme.secondaryText) {
                        togglePin(for: plan.id)
                    }

                    iconActionButton(systemName: "pencil", tint: theme.secondaryText) {
                        startEditing(plan)
                    }
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.white.opacity(isDarkThemeEnabled ? 0.045 : 0.56))
            )
            .onDrag {
                draggedPlanID = plan.id
                return NSItemProvider(object: plan.id.uuidString as NSString)
            }
            .contentShape(Rectangle())
            .accessibilityIdentifier("taskRow_\(plan.id.uuidString)")
        }
    }

    private func iconActionButton(systemName: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.body.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 36, height: 36)
                .background(Color.white.opacity(isDarkThemeEnabled ? 0.04 : 0.45), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func cardSurface(cornerRadius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(.ultraThinMaterial)
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(palette.surface)
            }
    }

    private func cardBorder(cornerRadius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .stroke(palette.border, lineWidth: 1)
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
        let fallbackContact = contact.isEmpty ? "google.user@tasktide.app" : contact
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
                let resolvedContact = contact.isEmpty ? "apple.user@tasktide.app" : contact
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
            persistCurrentWeek()
        }
    }

    private func togglePin(for id: UUID) {
        guard let index = weekPlans.firstIndex(where: { $0.id == id }) else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            weekPlans[index].isPinned.toggle()
            let toggled = weekPlans[index]
            applyPinAcrossWeeks(for: toggled.day, focus: toggled.focus, isPinned: toggled.isPinned)
            persistCurrentWeek()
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
            persistCurrentWeek()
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
            let previousPlan = weekPlans[index]
            withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                weekPlans[index] = DayPlan(
                    id: editingPlanID,
                    day: formDay,
                    focus: trimmedFocus,
                    isDone: weekPlans[index].isDone,
                    isPinned: weekPlans[index].isPinned
                )
                persistCurrentWeek()
            }

            if previousPlan.isPinned {
                syncPinnedPlanAcrossStoredWeeks(from: previousPlan, to: weekPlans[index])
            }
        } else {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                weekPlans.append(DayPlan(day: formDay, focus: trimmedFocus, isDone: false))
                persistCurrentWeek()
            }
        }

        resetForm()
    }

    private func deletePlan(id: UUID) {
        guard let deletedPlan = weekPlans.first(where: { $0.id == id }) else { return }

        withAnimation(.easeInOut(duration: 0.24)) {
            weekPlans.removeAll { $0.id == id }
            persistCurrentWeek()
        }

        if deletedPlan.isPinned {
            removePinnedPlanAcrossStoredWeeks(deletedPlan)
        }
    }

    private func movePlan(_ id: UUID, to day: String) {
        guard let index = weekPlans.firstIndex(where: { $0.id == id }) else { return }
        let currentPlan = weekPlans[index]
        guard currentPlan.day != day else { return }

        withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
            weekPlans[index] = DayPlan(
                id: currentPlan.id,
                day: day,
                focus: currentPlan.focus,
                isDone: currentPlan.isDone,
                isPinned: currentPlan.isPinned
            )
            expandedDay = day
            selectedCalendarDay = nil
            persistCurrentWeek()
        }

        if currentPlan.isPinned {
            syncPinnedPlanAcrossStoredWeeks(from: currentPlan, to: weekPlans[index])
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

    private func persistCurrentWeek() {
        plansByWeekOffset[selectedWeekOffset] = weekPlans
    }

    private func dropTargetBinding(for day: String) -> Binding<Bool> {
        Binding(
            get: { dropTargetDay == day },
            set: { isTargeted in
                dropTargetDay = isTargeted ? day : (dropTargetDay == day ? nil : dropTargetDay)
            }
        )
    }

    private func handleDrop(on day: String) -> Bool {
        defer {
            draggedPlanID = nil
            dropTargetDay = nil
        }

        guard let draggedPlanID else { return false }
        movePlan(draggedPlanID, to: day)
        return true
    }

    private func applyPinnedTemplates(to plans: inout [DayPlan], pinnedMap: [String: Set<String>]) {
        for (day, focuses) in pinnedMap {
            for focus in focuses {
                let exists = plans.contains { $0.day == day && $0.focus == focus }
                if !exists {
                    plans.append(DayPlan(day: day, focus: focus, isDone: false, isPinned: true))
                } else if let idx = plans.firstIndex(where: { $0.day == day && $0.focus == focus }) {
                    plans[idx].isPinned = true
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

    private func syncPinnedPlanAcrossStoredWeeks(from oldPlan: DayPlan, to newPlan: DayPlan) {
        for key in plansByWeekOffset.keys where key != selectedWeekOffset {
            var plans = plansByWeekOffset[key] ?? []

            guard let index = plans.firstIndex(where: { $0.day == oldPlan.day && $0.focus == oldPlan.focus && $0.isPinned }) else {
                plansByWeekOffset[key] = plans
                continue
            }

            let existing = plans[index]
            plans[index] = DayPlan(
                id: existing.id,
                day: newPlan.day,
                focus: newPlan.focus,
                isDone: existing.isDone,
                isPinned: true
            )

            plansByWeekOffset[key] = plans
        }
    }

    private func removePinnedPlanAcrossStoredWeeks(_ plan: DayPlan) {
        for key in plansByWeekOffset.keys where key != selectedWeekOffset {
            var plans = plansByWeekOffset[key] ?? []
            plans.removeAll { $0.day == plan.day && $0.focus == plan.focus && $0.isPinned }
            plansByWeekOffset[key] = plans
        }
    }
}

#Preview {
    ContentView()
}
