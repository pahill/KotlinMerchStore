import SwiftUI

struct RunningFilmsView: View {
    @EnvironmentObject private var store: CinemaStore

    var body: some View {
        NavigationStack {
            Group {
                if store.isLoadingFilms && store.films.isEmpty {
                    ProgressView("Loading films…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = store.filmError, store.films.isEmpty {
                    ContentUnavailableView(
                        "Couldn't load films",
                        systemImage: "film",
                        description: Text(error)
                    )
                } else if store.films.isEmpty {
                    ContentUnavailableView(
                        "No films right now",
                        systemImage: "film.stack",
                        description: Text("Check back soon to see what's playing.")
                    )
                } else {
                    List {
                        Section {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(alignment: .top, spacing: 14) {
                                    ForEach(store.films, id: \.self) { film in
                                        VStack(alignment: .leading, spacing: 8) {
                                            FilmPosterView(film: film, width: 150)
                                            Text(film)
                                                .font(.caption.weight(.semibold))
                                                .lineLimit(1)
                                                .foregroundStyle(.primary)
                                        }
                                        .frame(width: 150, alignment: .leading)
                                    }
                                }
                                .padding(.top, 2)
                                .padding(.bottom, 8)
                            }
                        } header: {
                            Text("Featured")
                        }
                        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))

                        Section {
                            ForEach(Array(store.films.enumerated()), id: \.element) { index, film in
                                filmRow(film, index: index)
                                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 10, trailing: 16))
                            }
                        } header: {
                            Text("Currently showing")
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Running films")
        }
    }

    private func filmRow(_ film: String, index: Int) -> some View {
        HStack(alignment: .top, spacing: 15) {
            FilmPosterView(film: film, height: 72)

            VStack(alignment: .leading, spacing: 7) {
                Text(film)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Label("\(store.ticketsSold(for: film)) tickets sold", systemImage: "ticket")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.indigo)
            }
            Spacer(minLength: 0)
        }
        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
    }
}
