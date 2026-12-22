import Foundation
import SwiftUI
import SwiftUISnapshotTesting
import Testing

struct MyView: View {
    @State var model: MyViewModel

    var body: some View {
        if model.loaded {
            Text("Loaded")
        } else {
            Text("Loading")
        }
    }
}

@MainActor
class MyViewModel: ObservableObject {
    @Published var loaded = false

    func load() async throws {
        try await Task.sleep(for: .milliseconds(100))
        loaded = true
    }
}

@MainActor
@Test
func testAsyncTask() async throws {
    let model = MyViewModel()
    let view = MyView(model: model)

    // Loading
    assertRender(view: view, device: .any)

    async let loading: Void = model.load()
    try #require(await expression(timeout: 10) { model.loaded })
    try await loading

    // Loaded
    assertRender(view: view, device: .any)
}
