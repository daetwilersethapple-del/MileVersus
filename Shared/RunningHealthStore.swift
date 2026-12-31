import HealthKit

struct RunningHealthStore {
    private let store = HKHealthStore()

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    func requestAccess() async throws {
        try await store.requestAuthorization(toShare: [], read: [HKObjectType.workoutType()])
    }

    func archive(on date: Date = .now) async throws -> RunningArchive {
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
            HKQuery.predicateForWorkouts(with: .running),
            HKQuery.predicateForSamples(withStart: nil, end: date, options: .strictEndDate)
        ])
        let workouts: [HKWorkout] = try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: .workoutType(), predicate: predicate, limit: HKObjectQueryNoLimit,
                sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]
            ) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: samples as? [HKWorkout] ?? [])
                }
            }
            store.execute(query)
        }
        let records = workouts.map {
            RunRecord(id: $0.uuid, start: $0.startDate,
                      meters: max(0, $0.totalDistance?.doubleValue(for: .meter()) ?? 0),
                      duration: $0.duration, source: $0.sourceRevision.source.name)
        }
        return RunningArchive(runs: records, updatedAt: date)
    }

    func observeChanges(_ changed: @escaping () -> Void) -> HKObserverQuery {
        let query = HKObserverQuery(sampleType: .workoutType(), predicate: HKQuery.predicateForWorkouts(with: .running)) { _, completion, error in
            if error == nil { changed() }
            completion()
        }
        store.execute(query)
        return query
    }

    func stop(_ query: HKObserverQuery) { store.stop(query) }
}
