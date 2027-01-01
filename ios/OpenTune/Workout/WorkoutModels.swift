import Foundation

/** One set of an exercise: weight, repetitions, or a timed interval. */
struct WorkoutSet: Codable, Hashable, Identifiable {
    var id = UUID()
    var weight: Double = 0
    var reps: Int = 0
    /** Duration of the set in seconds, for timed exercises. */
    var duration: Double = 0
}

/** An exercise with its sets. */
struct WorkoutExercise: Codable, Hashable, Identifiable {
    var id = UUID()
    var name: String = ""
    var sets: [WorkoutSet] = []
}

/** A saved workout. */
struct Workout: Codable, Hashable, Identifiable {
    var id = UUID()
    var title: String = ""
    var date: Date = Date()
    var exercises: [WorkoutExercise] = []
    /** Total duration of the workout in seconds. */
    var totalDuration: Double = 0
    var notes: String = ""
}
