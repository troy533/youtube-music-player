import OpenTuneCore
import SwiftUI

/** The parts of the library, each a page of its own. */
enum LibrarySection: String, CaseIterable, Hashable {
    case playlists = "Playlists", liked = "Liked", albums = "Albums", downloads = "Downloaded", history = "History"

    var title: String { self == .liked ? "Liked Songs" : rawValue }

    var icon: String {
        switch self {
        case .playlists: return "music.note.list"
        case .liked: return "heart"
        case .albums: return "square.stack"
        case .downloads: return "arrow.down.circle"
        case .history: return "clock"
        }
    }
}

/** Library: its parts as a list, then what was added lately as a grid. */
struct LibraryView: View {
    @EnvironmentObject private var library: Library

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(spacing: 0) {
                    ForEach(LibrarySection.allCases, id: \.self) { section in
                        NavigationLink(value: Route.library(section)) { row(section) }
                            .buttonStyle(RowButtonStyle())
                            .accessibilityIdentifier(section.rawValue)
                    }
                }
                .padding(.horizontal)
                recentlyAdded
            }
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle("Library")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                NavigationLink(value: Route.settings) { Image(systemName: "gearshape") }
                    .accessibilityLabel("Settings")
            }
        }
    }

    private func row(_ section: LibrarySection) -> some View {
        HStack(spacing: 14) {
            Image(systemName: section.icon).font(.title3).foregroundStyle(Theme.accent).frame(width: 28)
            Text(section.title).font(.title3).foregroundStyle(Color.primary)
            Spacer()
            Image(systemName: "chevron.right").font(.subheadline.weight(.semibold)).foregroundStyle(Color(uiColor: .tertiaryLabel))
        }
        .padding(.vertical, 11)
        .overlay(alignment: .bottom) { Theme.separator.frame(height: 0.5).padding(.leading, 42) }
        .contentShape(Rectangle())
    }

    /** Albums and playlists saved or made here, newest first. */
    private var added: [Added] {
        let saved = library.saved.map {
            Added(id: "s:" + $0.browseId, title: $0.title, subtitle: $0.subtitle, date: $0.savedAt,
                  route: .collection(browseId: $0.browseId, title: $0.title), cover: .art($0.thumbnailUrl))
        }
        let made = library.playlists.map {
            Added(id: "p:" + $0.id, title: $0.name, subtitle: "Playlist", date: $0.createdAt, route: .playlist(id: $0.id), cover: .playlist($0))
        }
        return Array((saved + made).sorted { $0.date > $1.date }.prefix(12))
    }

    @ViewBuilder private var recentlyAdded: some View {
        let items = added
        if !items.isEmpty {
            Text("Recently Added").font(.title2.bold()).foregroundStyle(Color.primary)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal)
                .padding(.top, 30)
                .padding(.bottom, 12)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), spacing: 14, alignment: .top)],
                      alignment: .leading, spacing: 22) {
                ForEach(items) { item in
                    NavigationLink(value: item.route) { AddedTile(item: item) }
                        .buttonStyle(.pressable)
                }
            }
            .padding(.horizontal)
        }
    }
}

/** Something in Recently Added. */
private struct Added: Identifiable {
    enum Cover { case art(String?), playlist(LocalPlaylist) }
    let id: String
    let title: String
    let subtitle: String
    let date: Date
    let route: Route
    let cover: Cover
}

private struct AddedTile: View {
    let item: Added

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Group {
                switch item.cover {
                case let .art(url): Artwork(url: url, size: Art.card, corner: Metrics.shelfCorner).aspectRatio(1, contentMode: .fit)
                case let .playlist(p): PlaylistCover(playlist: p)
                }
            }
            .shadow(color: .black.opacity(0.12), radius: 6, y: 3)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title).font(.footnote).foregroundStyle(Color.primary).lineLimit(1)
                Text(item.subtitle).font(.footnote).foregroundStyle(Theme.subtle).lineLimit(1)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/** One part of the library: playlists, liked songs, saved albums, downloads or history. */
struct LibrarySectionView: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var library: Library
    @Environment(\.openRoute) private var openRoute
    let section: LibrarySection
    @State private var confirmClear = false
    @State private var naming = false
    @State private var newName = ""
    @State private var importing = false

    var body: some View {
        List {
            switch section {
            case .playlists: playlists
            case .liked: liked
            case .albums: albums
            case .downloads: downloads
            case .history: history
            }
        }
        .listStyle(.plain)
        .navigationTitle(section.title)
        .confirmationDialog("Clear listening history?", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Clear", role: .destructive) { library.clearHistory() }
        }
        .alert("New playlist", isPresented: $naming) {
            TextField("Name", text: $newName)
            Button("Create") {
                let id = library.createPlaylist(newName)
                newName = ""
                openRoute?(.playlist(id: id))
            }
            Button("Cancel", role: .cancel) { newName = "" }
        }
        // A finished import is cleared once the sheet is gone, however it was closed.
        .sheet(isPresented: $importing, onDismiss: { PlaylistImporter.shared.dismiss() }) {
            ImportView(library: library) { openRoute?(.playlist(id: $0)) }
        }
    }

    @ViewBuilder private var playlists: some View {
        Button { naming = true } label: { actionRow("New Playlist…", "plus") }
            .buttonStyle(RowButtonStyle())
        Button { importing = true } label: { actionRow("Import from Spotify", "square.and.arrow.down") }
            .buttonStyle(RowButtonStyle())
        ForEach(library.playlists) { p in
            Button { openRoute?(.playlist(id: p.id)) } label: {
                coverRow(title: p.name, subtitle: songCount(p.songs.count)) { PlaylistCover(playlist: p, corner: 6) }
            }
            .buttonStyle(RowButtonStyle())
            .swipeActions { Button(role: .destructive) { library.deletePlaylist(p.id) } label: { Label("Delete", systemImage: "trash") } }
        }
        if library.playlists.isEmpty {
            empty("No Playlists Yet", "Make one here, or add a song to one from its menu.")
        }
    }

    @ViewBuilder private var liked: some View {
        if library.liked.isEmpty {
            empty("No Liked Songs Yet", "Tap the heart in the player to keep a song here.")
        } else {
            playShuffle(library.liked, source: "liked")
            Button { library.downloadAll(library.liked) } label: { actionRow("Download All", "arrow.down.circle") }
                .buttonStyle(RowButtonStyle())
            ForEach(Array(library.liked.enumerated()), id: \.element.videoId) { i, song in
                SongRow(song: song) { player.play(library.liked, from: i, source: "liked") }
            }
            footer(songsFooter(library.liked))
        }
    }

    @ViewBuilder private var albums: some View {
        if library.saved.isEmpty {
            empty("No Saved Albums or Playlists", "Tap + at the top of an album or playlist to keep it here.")
        } else {
            ForEach(library.saved) { item in
                Button { openRoute?(.collection(browseId: item.browseId, title: item.title)) } label: {
                    coverRow(title: item.title, subtitle: item.subtitle) { Artwork(url: item.thumbnailUrl, corner: 6) }
                }
                .buttonStyle(RowButtonStyle())
                .swipeActions { Button(role: .destructive) { library.toggleSaved(item) } label: { Label("Remove", systemImage: "minus.circle") } }
            }
        }
    }

    @ViewBuilder private var downloads: some View {
        let collections = library.downloadedCollections
        let all = library.downloads.map(\.song)
        let singles = library.looseDownloads.map(\.song)
        if all.isEmpty && library.downloading.isEmpty {
            empty("Nothing Downloaded", "Choose Download in a song's menu, or Download all on an album or playlist, to listen without the internet.")
        } else {
            if !all.isEmpty { playShuffle(all) }
            if !library.downloading.isEmpty {
                Text("Downloading \(library.downloading.count)…").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.accent)
            }
            ForEach(collections) { c in
                downloadedCollectionRow(c)
                    .swipeActions { Button(role: .destructive) { library.removeDownloadCollection(c.id) } label: { Label("Remove", systemImage: "trash") } }
            }
            if !singles.isEmpty {
                if !collections.isEmpty { listHeader("Songs") }
                ForEach(Array(singles.enumerated()), id: \.element.videoId) { i, song in
                    SongRow(song: song) { player.play(singles, from: i) }
                        .swipeActions { Button(role: .destructive) { library.removeDownload(song.videoId) } label: { Label("Remove", systemImage: "trash") } }
                }
            }
            if !all.isEmpty {
                footer("\(songsFooter(all)) · \(ByteCountFormatter.string(fromByteCount: library.downloadedBytes, countStyle: .file)) on this phone")
            }
        }
    }

    /** A downloaded album or playlist: its cover and name, how many of its songs are on the phone, and progress while saving. */
    private func downloadedCollectionRow(_ c: DownloadedCollection) -> some View {
        let songs = library.downloadedSongs(in: c)
        let saving = library.downloadingCount(in: c)
        let kind = c.kind == .album ? "Album" : "Playlist"
        let detail = saving > 0 ? "Saving \(saving)…" : songCount(songs.count)
        let meta = c.subtitle.isEmpty ? "\(kind) · \(detail)" : "\(c.subtitle) · \(detail)"
        return Button { openRoute?(.downloaded(id: c.id)) } label: {
            HStack(spacing: 12) {
                Artwork(url: c.thumbnailUrl, corner: 6).frame(width: 56, height: 56)
                VStack(alignment: .leading, spacing: 2) {
                    Text(c.title).font(.body).foregroundStyle(Color.primary).lineLimit(1)
                    Text(meta).font(.subheadline).foregroundStyle(Theme.subtle).lineLimit(1)
                }
                Spacer(minLength: 0)
                if saving > 0 {
                    Image(systemName: "arrow.down.circle").font(.title3).foregroundStyle(Theme.accent).accessibilityLabel("Downloading")
                }
            }
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowButtonStyle())
        .accessibilityElement(children: .combine)
    }

    private func listHeader(_ title: String) -> some View {
        Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.subtle)
            .listRowSeparator(.hidden)
            .padding(.top, 6)
    }

    @ViewBuilder private var history: some View {
        let history = library.history
        if history.isEmpty {
            empty("Nothing Played Yet", "Songs you listen to show up here. They stay on this phone.")
        } else {
            ForEach(Array(history.enumerated()), id: \.offset) { _, record in
                SongRow(song: record.song) { player.play([record.song]) }
            }
            Button("Clear History", role: .destructive) { confirmClear = true }
                .frame(maxWidth: .infinity)
                .listRowSeparator(.hidden)
                .padding(.vertical, 8)
        }
    }

    private func playShuffle(_ songs: [Song], source: String? = nil) -> some View {
        PlayShuffleButtons(play: { player.play(songs, source: source) }, shuffle: { player.playShuffled(songs, source: source) })
            .padding(.vertical, 6)
            .listRowSeparator(.hidden)
    }

    /** "New Playlist…" and the like: the app's colour on a grey square, as the first rows of the list. */
    private func actionRow(_ title: String, _ icon: String) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Theme.card)
                Image(systemName: icon).font(.title2).foregroundStyle(Theme.accent)
            }
            .frame(width: 56, height: 56)
            Text(title).font(.body).foregroundStyle(Theme.accent)
            Spacer()
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
    }

    private func coverRow<Cover: View>(title: String, subtitle: String, @ViewBuilder cover: () -> Cover) -> some View {
        HStack(spacing: 12) {
            cover().frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body).foregroundStyle(Color.primary).lineLimit(1)
                Text(subtitle).font(.subheadline).foregroundStyle(Theme.subtle).lineLimit(1)
            }
            Spacer()
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
    }

    private func footer(_ text: String) -> some View {
        Text(text).font(.footnote).foregroundStyle(Theme.subtle).listRowSeparator(.hidden)
    }

    private func empty(_ title: String, _ message: String) -> some View {
        EmptyNote(icon: section.icon, title: title, message: message).listRowSeparator(.hidden)
    }
}

/** A downloaded album or playlist: its cover, name, Play and Shuffle, then its songs in their order. */
struct DownloadedCollectionView: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var library: Library
    @Environment(\.dismiss) private var dismiss
    let id: String
    @State private var confirmRemove = false

    var body: some View {
        Group {
            if let c = library.downloadedCollections.first(where: { $0.id == id }) {
                let songs = library.downloadedSongs(in: c)
                List {
                    header(c, songs: songs).listRowSeparator(.hidden)
                    ForEach(Array(songs.enumerated()), id: \.element.videoId) { i, song in
                        SongRow(song: song, number: c.kind == .album ? i + 1 : nil) { player.play(songs, from: i, source: c.id) }
                            .swipeActions { Button(role: .destructive) { library.removeDownload(song.videoId) } label: { Label("Remove", systemImage: "trash") } }
                    }
                    if !songs.isEmpty {
                        Text(songsFooter(songs)).font(.footnote).foregroundStyle(Theme.subtle).listRowSeparator(.hidden)
                    }
                }
                .listStyle(.plain)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Menu {
                            Button(role: .destructive) { confirmRemove = true } label: { Label("Remove download", systemImage: "trash") }
                        } label: { Image(systemName: "ellipsis.circle") }
                        .accessibilityLabel("More")
                    }
                }
                .confirmationDialog("Remove this download?", isPresented: $confirmRemove, titleVisibility: .visible) {
                    Button("Remove", role: .destructive) {
                        library.removeDownloadCollection(id)
                        dismiss()
                    }
                }
            } else {
                Text("These downloads were removed.").foregroundStyle(Theme.subtle)
            }
        }
        .background(Theme.background)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func header(_ c: DownloadedCollection, songs: [Song]) -> some View {
        VStack(spacing: 0) {
            PageHeader(title: c.title, meta: "\(c.kind == .album ? "Album" : "Playlist") · Downloaded") {
                Artwork(url: c.thumbnailUrl, size: Art.header, corner: Metrics.pageCorner)
            }
            PlayShuffleButtons(play: { player.play(songs, source: c.id) }, shuffle: { player.playShuffled(songs, source: c.id) })
                .padding(.top, 20)
                .padding(.bottom, 6)
                .disabled(songs.isEmpty)
                .opacity(songs.isEmpty ? 0.5 : 1)
        }
    }
}

/** A playlist made on the phone: play it, reorder it, rename it, download it. */
struct LocalPlaylistView: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var library: Library
    @Environment(\.dismiss) private var dismiss
    let id: String
    @State private var renaming = false
    @State private var name = ""
    @State private var confirmDelete = false
    @State private var titleShown = false
    @State private var barBottom: CGFloat = 100

    var body: some View {
        Group {
            if let p = library.playlist(id) {
                List {
                    header(p).listRowSeparator(.hidden)
                    ForEach(Array(p.songs.enumerated()), id: \.element.videoId) { i, song in
                        SongRow(song: song, inPlaylist: id) { player.play(p.songs, from: i, source: id) }
                    }
                    .onDelete { offsets in offsets.map { p.songs[$0].videoId }.forEach { library.remove($0, from: id) } }
                    .onMove { from, to in
                        var songs = p.songs
                        songs.move(fromOffsets: from, toOffset: to)
                        library.reorder(id, songs)
                    }
                    if p.songs.isEmpty {
                        Text("Add songs from any song's menu: Add to playlist.")
                            .font(.subheadline).foregroundStyle(Theme.subtle).frame(maxWidth: .infinity).padding(.vertical, 30)
                            .listRowSeparator(.hidden)
                    } else {
                        Text(songsFooter(p.songs)).font(.footnote).foregroundStyle(Theme.subtle).listRowSeparator(.hidden)
                    }
                }
                .listStyle(.plain)
                .onGlobalFrame { f in if f.minY > 0, f.minY != barBottom { barBottom = f.minY } }
                .navigationTitle(titleShown ? p.name : "")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .navigationBarTrailing) {
                        EditButton()
                        Menu {
                            Button { name = p.name; renaming = true } label: { Label("Rename", systemImage: "pencil") }
                            Button {
                                library.downloadCollection(id: "local:" + p.id, kind: .playlist, title: p.name, subtitle: "Playlist", thumbnailUrl: p.covers.first, songs: p.songs)
                            } label: { Label("Download all", systemImage: "arrow.down.circle") }
                            Button(role: .destructive) { confirmDelete = true } label: { Label("Delete playlist", systemImage: "trash") }
                        } label: { Image(systemName: "ellipsis.circle") }
                        .accessibilityLabel("More")
                    }
                }
            } else {
                Text("This playlist was deleted.").foregroundStyle(Theme.subtle)
            }
        }
        .background(Theme.background)
        .alert("Rename playlist", isPresented: $renaming) {
            TextField("Name", text: $name)
            Button("Save") { library.renamePlaylist(id, to: name) }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Delete this playlist?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                library.deletePlaylist(id)
                dismiss()
            }
        }
    }

    private func header(_ p: LocalPlaylist) -> some View {
        VStack(spacing: 0) {
            PageHeader(title: p.name, meta: "Playlist", titleMoved: { y in
                let shown = y < barBottom
                if shown != titleShown { titleShown = shown }
            }) {
                PlaylistCover(playlist: p, corner: Metrics.pageCorner)
            }
            PlayShuffleButtons(play: { player.play(p.songs, source: p.id) }, shuffle: { player.playShuffled(p.songs, source: p.id) })
                .padding(.top, 20)
                .padding(.bottom, 6)
                .disabled(p.songs.isEmpty)
                .opacity(p.songs.isEmpty ? 0.5 : 1)
        }
    }
}
