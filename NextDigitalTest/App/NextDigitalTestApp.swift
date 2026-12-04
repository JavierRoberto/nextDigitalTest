import SwiftUI

@main
struct NextDigitalTestApp: App {
    @State private var searchViewModel: SearchViewModel

    init() {
        let container = AppContainer()
        _searchViewModel = State(initialValue: container.makeSearchViewModel())
    }

    var body: some Scene {
        WindowGroup {
            SearchView(viewModel: searchViewModel)
        }
    }
}
