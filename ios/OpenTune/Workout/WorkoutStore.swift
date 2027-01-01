import Foundation
import OpenTuneCore

/** Saves and loads the list of past workouts. */
@MainActor
final class WorkoutStore: ObservableObject {
    @Published private(set) var workouts: [Workout] = []

    private let url: URL

    init() {
        let folder = Library.folder
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        url = folder.appendingPathComponent("workouts.json")
        load()
    }

    func load() {
        guard let data = try? Data(contentsOf: url) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let list = try? decoder.decode([Workout].self, from: data) {
            workouts = list.sorted { $0.date > $1.date }
        }
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .prettyPrinted
        guard let data = try? encoder.encode(workouts) else { return }
        try? data.write(to: url, options: .atomic)
    }

    func add(_ workout: Workout) {
        workouts.insert(workout, at: 0)
        workouts.sort { $0.date > $1.date }
        save()
    }

    func update(_ workout: Workout) {
        if let i = workouts.firstIndex(where: { $0.id == workout.id }) {
            workouts[i] = workout
            save()
        }
    }

    func delete(_ workout: Workout) {
        workouts.removeAll { $0.id == workout.id }
        save()
    }

    func delete(at offsets: IndexSet) {
        let ids = offsets.map { workouts[$0].id }
        workouts.removeAll { ids.contains($0.id) }
        save()
    }
}
