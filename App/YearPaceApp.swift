import SwiftUI

@main
struct MileVersusApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

@MainActor
struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    @StateObject private var model = PaceModel()
    @State private var showingSettings = false

    private var appearance: PaceAppearance { model.preferences.resolved(for: colorScheme) }

    var body: some View {
        TabView {
            OverviewView(model: model, appearance: appearance, openInfo: { showingSettings = true })
                .background(appearance.backgroundColor.ignoresSafeArea())
                .tabItem { Label(Copy.overview.text, systemImage: "chart.xyaxis.line") }
            HistoryView(model: model, appearance: appearance)
                .background(appearance.backgroundColor.ignoresSafeArea())
                .tabItem { Label(Copy.history.text, systemImage: "calendar") }
            GoalsView(model: model, appearance: appearance, openInfo: { showingSettings = true })
                .tabItem { Label(Copy.goals.text, systemImage: "target") }
        }
        .background(appearance.backgroundColor.ignoresSafeArea())
        .toolbarBackground(.hidden, for: .tabBar)
        .sheet(isPresented: $showingSettings) {
            SettingsView(model: model, appearance: appearance)
        }
        .font(appearance.type(.body))
        .foregroundStyle(appearance.primaryColor)
        .tint(appearance.highlightColor)
        .preferredColorScheme(model.preferences.theme.preferredScheme)
        .task { await model.refresh() }
        .onChange(of: model.preferences) { _, _ in model.savePreferences() }
        .onChange(of: model.goals) { _, _ in model.savePreferences() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await model.refresh() } }
        }
    }
}

struct PaceSplitLayout<Leading: View, Trailing: View>: View {
    let appearance: PaceAppearance
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        GeometryReader { geometry in
            if geometry.size.width >= 640 && !dynamicTypeSize.isAccessibilitySize {
                HStack(alignment: .top, spacing: 0) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) { leading }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(24)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .frame(width: (geometry.size.width - 1) / 2)
                    Rectangle().fill(appearance.primaryColor.opacity(0.08)).frame(width: 1)
                        .accessibilityHidden(true)
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 24) { trailing }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(24)
                            .padding(.bottom, 24)
                    }
                    .frame(maxWidth: .infinity)
                }
                .accessibilityIdentifier("layout.split")
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 24) {
                        leading
                        trailing
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(24)
                    .padding(.bottom, 24)
                }
                .accessibilityIdentifier("layout.stacked")
            }
        }
        .background(appearance.backgroundColor.ignoresSafeArea())
    }
}

struct PacePanel<Content: View>: View {
    let appearance: PaceAppearance
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 16) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(22)
            .background(appearance.surfaceColor, in: RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(appearance.primaryColor.opacity(0.09)))
            .shadow(color: appearance.primaryColor.opacity(appearance.isLight ? 0.035 : 0), radius: 20, y: 8)
    }
}

struct PaceActionButtonStyle: ButtonStyle {
    let appearance: PaceAppearance
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(appearance.type(.button))
            .foregroundStyle(appearance.buttonTextColor)
            .padding(.horizontal, 22)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity, minHeight: 60)
            .background(appearance.highlightColor.gradient, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(.white.opacity(0.18)))
            .shadow(color: appearance.highlightColor.opacity(isEnabled ? 0.22 : 0), radius: 16, y: 8)
            .opacity(isEnabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.18), value: configuration.isPressed)
    }
}

struct HealthConnectButton: View {
    let appearance: PaceAppearance
    var refreshing = false
    var isLoading = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14).fill(appearance.buttonTextColor.opacity(0.13))
                    if isLoading {
                        ProgressView().tint(appearance.buttonTextColor)
                    } else {
                        Image(systemName: "heart.fill").font(appearance.type(.metric))
                    }
                }
                .frame(width: 46, height: 46)
                VStack(alignment: .leading, spacing: 5) {
                    Text((refreshing ? Copy.refreshHealth : .connectHealth).text)
                    Text(Copy.healthButtonDetail.text).font(appearance.type(.caption))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: refreshing ? "arrow.clockwise" : "arrow.up.right")
            }
        }
        .buttonStyle(PaceActionButtonStyle(appearance: appearance))
        .disabled(isLoading)
    }
}

struct SettingsView: View {
    @ObservedObject var model: PaceModel
    let appearance: PaceAppearance
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 12) {
                        Image(systemName: "gearshape")
                            .font(appearance.type(.hero))
                            .foregroundStyle(appearance.highlightColor)
                        Text(Copy.settings.text).font(appearance.type(.hero))
                        Text(Copy.healthButtonDetail.text).foregroundStyle(appearance.secondaryColor)
                    }
                    PacePanel(appearance: appearance) {
                        Label(Copy.info.text, systemImage: "heart.fill").font(appearance.type(.heading))
                        Text(Copy.healthDisclosure.text)
                        Text(Copy.privacyExplanation.text).foregroundStyle(appearance.secondaryColor)
                        if RunningHealthStore.isAvailable {
                            HealthConnectButton(appearance: appearance, refreshing: model.hasRequestedAccess, isLoading: model.isLoading) {
                                Task { await model.refresh(requestAccess: true) }
                            }
                            .accessibilityIdentifier("info.connect")
                        } else {
                            Text(Copy.healthUnavailable.text)
                        }
                        if let error = model.errorMessage { Text(error).foregroundStyle(appearance.highlightColor) }
                        if let archive = model.archive {
                            Text(Copy.lastRead.format(archive.updatedAt.formatted(date: .abbreviated, time: .shortened)))
                                .font(appearance.type(.caption))
                        }
                    }
                    AppearancePicker(appearance: $model.preferences)
                    PacePanel(appearance: appearance) {
                        Text(Copy.privacyPolicy.text).font(appearance.type(.heading))
                        Text(Copy.privacyPolicyBody.text)
                        Text(Copy.healthAccuracy.text).foregroundStyle(appearance.secondaryColor)
                    }
                    Text(Copy.widgetInstructionsTitle.text).font(appearance.type(.heading))
                    Text(Copy.widgetInstructions.text)
                    Text(Copy.configureWidgets.text)
                    Text(Copy.refreshInstructions.text)
                    #if DEBUG
                    PacePanel(appearance: appearance) {
                        Label(Copy.developer.text, systemImage: "hammer").font(appearance.type(.heading))
                        Toggle(Copy.sampleData.text, isOn: Binding(get: { model.sampleMode }, set: model.setSampleMode))
                            .accessibilityIdentifier("developer.samples")
                        Text(Copy.sampleDisclosure.text).font(appearance.type(.caption))
                    }
                    #endif
                }
                .padding(24)
                .padding(.bottom, 20)
            }
            .background(appearance.backgroundColor.ignoresSafeArea())
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(Copy.done.text) { dismiss() }
                }
            }
        }
        .font(appearance.type(.detail))
        .foregroundStyle(appearance.primaryColor)
        .tint(appearance.highlightColor)
        .presentationDragIndicator(.visible)
    }
}
