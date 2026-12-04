import SwiftUI

struct SearchView: View {
    @Bindable var viewModel: SearchViewModel

    var body: some View {
        NavigationStack {
            contentView
                .navigationTitle("Buscar música")
                .searchable(
                    text: $viewModel.query,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Buscar canciones o artistas"
                )
                .onChange(of: viewModel.query) { _, newValue in
                    viewModel.onQueryChanged(newValue)
                }
                .onSubmit(of: .search) {
                    viewModel.submitSearch()
                }
                .navigationDestination(for: Track.self) { track in
                    TrackDetailView(track: track)
                }
        }
    }

    @ViewBuilder
    private var contentView: some View {
        switch viewModel.state {
        case .idle:
            ContentUnavailableView(
                "Busca tu música",
                systemImage: "magnifyingglass",
                description: Text("Escribe el nombre de una canción o artista para empezar.")
            )
            .accessibilityIdentifier("search_idle_view")

        case .loading:
            ProgressView("Buscando...")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityIdentifier("search_loading_view")

        case .loaded(let tracks):
            List(tracks) { track in
                NavigationLink(value: track) {
                    TrackRowView(track: track)
                }
            }
            .listStyle(.plain)
            .accessibilityIdentifier("search_results_list")

        case .empty(let query):
            ContentUnavailableView.search(text: query)
                .accessibilityIdentifier("search_empty_view")

        case .error(let message):
            ContentUnavailableView {
                Label("No se pudieron cargar los resultados", systemImage: "exclamationmark.triangle")
            } description: {
                Text(message)
            } actions: {
                Button("Reintentar") {
                    viewModel.retry()
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("retry_button")
            }
            .accessibilityIdentifier("search_error_view")
        }
    }
}

#if DEBUG
private struct PreviewSearchTracksUseCase: SearchTracksUseCase {
    let result: Result<[Track], SearchError>

    func execute(query: String) async throws -> [Track] {
        try result.get()
    }
}

private let previewSampleTracks: [Track] = [
    Track(
        id: 1,
        title: "Bohemian Rhapsody",
        artistName: "Queen",
        albumName: "A Night at the Opera",
        genre: "Rock",
        releaseDate: Date(timeIntervalSince1970: 183_945_600),
        durationMillis: 354_000,
        price: 1.29,
        currency: "EUR",
        artworkThumbnailURL: nil,
        artworkLargeURL: nil
    ),
    Track(
        id: 2,
        title: "Don't Stop Me Now",
        artistName: "Queen",
        albumName: "Jazz",
        genre: "Rock",
        releaseDate: Date(timeIntervalSince1970: 279_504_000),
        durationMillis: 209_000,
        price: 1.29,
        currency: "EUR",
        artworkThumbnailURL: nil,
        artworkLargeURL: nil
    )
]

#Preview("Inicial") {
    SearchView(
        viewModel: SearchViewModel(
            searchTracksUseCase: PreviewSearchTracksUseCase(result: .success([]))
        )
    )
}

#Preview("Con resultados") {
    let viewModel = SearchViewModel(
        searchTracksUseCase: PreviewSearchTracksUseCase(result: .success(previewSampleTracks)),
        debounceDuration: .zero
    )
    SearchView(viewModel: viewModel)
        .onAppear {
            viewModel.query = "Queen"
            viewModel.submitSearch()
        }
}

#Preview("Error") {
    let viewModel = SearchViewModel(
        searchTracksUseCase: PreviewSearchTracksUseCase(result: .failure(.networkUnavailable)),
        debounceDuration: .zero
    )
    SearchView(viewModel: viewModel)
        .onAppear {
            viewModel.query = "Queen"
            viewModel.submitSearch()
        }
}
#endif
