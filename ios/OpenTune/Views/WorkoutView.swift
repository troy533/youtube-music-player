import OpenTuneCore
import SwiftUI

/** A screen for logging a workout and getting music to match its length. */
struct WorkoutView: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var library: Library

    @StateObject private var store = WorkoutStore()

    @State private var title = ""
    @State private var totalMinutesText = ""
    @State private var notes = ""
    @State private var exercises: [WorkoutExercise] = []
    @State private var finding = false
    @State private var foundSongs: [Song] = []
    @State private var message: String?

    private var totalDuration: Double {
        if let minutes = Double(totalMinutesText), minutes > 0 { return minutes * 60 }
        return exercises.flatMap(\.sets).compactMap(\.duration).reduce(0, +)
    }

    var body: some View {
        Form {
                Section("Workout") {
                    TextField("Title", text: $title)
                    TextField("Total duration (minutes)", text: $totalMinutesText)
                        .keyboardType(.decimalPad)
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section {
                    ForEach($exercises) { $exercise in
                        ExerciseEditor(exercise: $exercise)
                    }
                    Button {
                        exercises.append(WorkoutExercise(name: "", sets: []))
                    } label: {
                        Label("Add exercise", systemImage: "plus.circle")
                    }
                } header: {
                    Text("Exercises")
                }

                Section("Music") {
                    Button {
                        findSongs()
                    } label: {
                        if finding {
                            ProgressView()
                        } else {
                            Label("Find songs", systemImage: "music.note.list")
                        }
                    }
                    .disabled(finding || totalDuration <= 0)

                    if !foundSongs.isEmpty {
                        Text("\(foundSongs.count) songs, \(songsFooter(foundSongs))")
                            .font(.footnote)
                            .foregroundStyle(Theme.subtle)
                        Button {
                            library.downloadAll(foundSongs)
                        } label: {
                            Label("Download playlist", systemImage: "arrow.down.circle")
                        }
                        Button {
                            player.play(foundSongs)
                        } label: {
                            Label("Play playlist", systemImage: "play.fill")
                        }
                    }
                    if let message {
                        Text(message).font(.footnote).foregroundStyle(Theme.subtle)
                    }
                }

                Section {
                    Button {
                        saveWorkout()
                    } label: {
                        Label("Save workout", systemImage: "checkmark.circle")
                    }
                    .disabled(exercises.isEmpty && totalDuration <= 0)
                }

                if !store.workouts.isEmpty {
                    Section("History") {
                        ForEach(store.workouts) { workout in
                            WorkoutHistoryRow(workout: workout) {
                                title = workout.title
                                totalMinutesText = String(format: "%.0f", workout.totalDuration / 60)
                                notes = workout.notes
                                exercises = workout.exercises
                            }
                        }
                        .onDelete { offsets in
                            store.delete(at: offsets)
                        }
                    }
                }
            }
            .navigationTitle("Workout")
    }

    private func saveWorkout() {
        let workout = Workout(
            title: title.isEmpty ? "Workout" : title,
            date: Date(),
            exercises: exercises,
            totalDuration: totalDuration,
            notes: notes
        )
        store.add(workout)
        message = "Saved."
    }

    private func findSongs() {
        finding = true
        message = nil
        Task {
            var collected: [Song] = []
            for query in ["workout high bpm", "gym motivation", "workout mix"] {
                if let results = try? await MusicRepository.search(query) {
                    for result in results {
                        switch result {
                        case let .topTrack(song), let .track(song):
                            if !collected.contains(where: { $0.videoId == song.videoId }) {
                                collected.append(song)
                            }
                        default:
                            break
                        }
                    }
                }
            }

            let targetMs = Int64(totalDuration * 1000)
            var chosen: [Song] = []
            var total: Int64 = 0
            for song in collected {
                if total >= targetMs { break }
                chosen.append(song)
                total += song.durationMs
            }
            if chosen.isEmpty {
                chosen = Array(collected.prefix(10))
            }

            await MainActor.run {
                foundSongs = chosen
                finding = false
                if chosen.isEmpty {
                    message = "No songs found."
                } else {
                    player.play(chosen)
                }
            }
        }
    }
}

/** Editor for a single exercise and its sets. */
private struct ExerciseEditor: View {
    @Binding var exercise: WorkoutExercise

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Exercise name", text: $exercise.name)
            ForEach($exercise.sets) { $set in
                HStack {
                    TextField("kg", value: $set.weight, format: .number)
                        .keyboardType(.decimalPad)
                        .frame(width: 60)
                    TextField("reps", value: $set.reps, format: .number)
                        .keyboardType(.numberPad)
                        .frame(width: 60)
                    TextField("sec", value: $set.duration, format: .number)
                        .keyboardType(.decimalPad)
                        .frame(width: 60)
                    Spacer()
                    Button(role: .destructive) {
                        exercise.sets.removeAll { $0.id == set.id }
                    } label: {
                        Image(systemName: "minus.circle")
                    }
                    .buttonStyle(.plain)
                }
            }
            Button {
                exercise.sets.append(WorkoutSet())
            } label: {
                Label("Add set", systemImage: "plus")
                    .font(.footnote)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }
}

/** A row in the workout history. */
private struct WorkoutHistoryRow: View {
    let workout: Workout
    let onLoad: () -> Void

    var body: some View {
        Button(action: onLoad) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(workout.title).foregroundStyle(Color.primary)
                    Text(workout.date, style: .date).font(.caption).foregroundStyle(Theme.subtle)
                }
                Spacer()
                Text(formatTime(workout.totalDuration)).font(.caption).foregroundStyle(Theme.subtle)
            }
        }
        .buttonStyle(.plain)
    }
}
