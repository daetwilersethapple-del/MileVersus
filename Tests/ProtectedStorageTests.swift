import XCTest

final class ProtectedStorageTests: XCTestCase {
    private func directory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock { try FileManager.default.removeItem(at: url) }
        return url
    }

    func testArchiveIsProtectedAndExcludedFromBackup() throws {
        let directory = try directory()
        let store = ProtectedArchiveStore(directory: directory)
        let archive = RunningArchive(runs: [RunRecord(id: UUID(), start: .now, meters: 5000, duration: 1800, source: "Tests")], updatedAt: .now)
        try store.save(archive)
        XCTAssertEqual(store.load(), archive)
        let file = directory.appendingPathComponent("running-history.json")
        XCTAssertEqual(try file.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup, true)
    }

    func testCompleteProtectionClassOnPhysicalDevice() throws {
        #if targetEnvironment(simulator)
        throw XCTSkip("iOS Data Protection class metadata is not exposed by the simulator; verify on a physical iPhone.")
        #else
        let directory = try directory()
        try ProtectedArchiveStore(directory: directory).save(RunningArchive(runs: [], updatedAt: .now))
        let file = directory.appendingPathComponent("running-history.json")
        let attributes = try FileManager.default.attributesOfItem(atPath: file.path)
        XCTAssertEqual(attributes[.protectionKey] as? FileProtectionType, .complete)
        #endif
    }

    func testUnavailableContainerAndCorruptCacheAreHandled() throws {
        XCTAssertNil(ProtectedArchiveStore(directory: nil).load())
        XCTAssertThrowsError(try ProtectedArchiveStore(directory: nil).save(RunningArchive(runs: [], updatedAt: .now)))
        let directory = try directory()
        try Data("corrupt".utf8).write(to: directory.appendingPathComponent("running-history.json"))
        XCTAssertNil(ProtectedArchiveStore(directory: directory).load())
    }

    func testLegacySnapshotIsRetainedInProtectedFileBeforeRemovingPreference() throws {
        let suite = "MileVersusTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let data = try JSONEncoder().encode(YearProgress(miles: 10, measuredAt: .now))
        defaults.set(data, forKey: "yearProgress")
        let store = ProgressStore(defaults: defaults)
        XCTAssertThrowsError(try store.migrateLegacySnapshot(to: nil))
        XCTAssertEqual(defaults.data(forKey: "yearProgress"), data)
        let directory = try directory()
        try store.migrateLegacySnapshot(to: directory)
        XCTAssertNil(defaults.data(forKey: "yearProgress"))
        XCTAssertEqual(try Data(contentsOf: directory.appendingPathComponent("legacy-year-progress.json")), data)
    }
}
