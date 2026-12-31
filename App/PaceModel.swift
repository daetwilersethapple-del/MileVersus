import SwiftUI
import HealthKit
import WidgetKit

@MainActor
final class PaceModel: ObservableObject {
    @Published var archive = ProtectedArchiveStore().load()
    @Published var goals = GoalStore().load()
    @Published var preferences = AppearanceStore().load()
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var hasRequestedAccess = ProgressStore().hasRequestedAccess
    @Published private(set) var sampleMode = false

    private let health = RunningHealthStore()
    private var observer: HKObserverQuery?
    #if DEBUG
    private let sampleArchive = SampleData.archive()
    #endif

    init() {
        do {
            try ProgressStore().migrateLegacySnapshot()
        } catch {
            errorMessage = Copy.storageError.text
        }
        #if DEBUG
        sampleMode = SampleData.isEnabled
        #endif
    }

    var displayedArchive: RunningArchive? {
        #if DEBUG
        if sampleMode { return sampleArchive }
        #endif
        return archive
    }

    func insights(now: Date = .now) -> RunningInsights {
        RunningInsights(archive: displayedArchive ?? RunningArchive(runs: [], updatedAt: now), goals: goals, now: now)
    }

    func savePreferences() {
        AppearanceStore().save(preferences)
        GoalStore().save(goals)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func setSampleMode(_ value: Bool) {
        #if DEBUG
        SampleData.isEnabled = value
        sampleMode = value
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    func refresh(requestAccess: Bool = false) async {
        guard !isLoading, RunningHealthStore.isAvailable, requestAccess || hasRequestedAccess else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            if requestAccess {
                try await health.requestAccess()
                ProgressStore().hasRequestedAccess = true
                hasRequestedAccess = true
            }
            if observer == nil {
                observer = health.observeChanges { [weak self] in
                    Task { @MainActor in await self?.refresh() }
                }
            }
            let latest = try await health.archive()
            archive = latest
            do {
                try ProtectedArchiveStore().save(latest)
            } catch {
                errorMessage = Copy.storageError.text
            }
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            errorMessage = Copy.healthReadError.text
        }
    }
}
