import Foundation

struct Bookmark: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var url: String
}

final class BookmarkStore: ObservableObject {
    @Published var items: [Bookmark] = [] { didSet { save() } }
    private let key = "ragucci.bookmarks"

    init() { load() }

    func contains(_ url: String) -> Bool { items.contains { $0.url == url } }

    func toggle(title: String, url: String) {
        if let i = items.firstIndex(where: { $0.url == url }) { items.remove(at: i) }
        else { items.insert(Bookmark(title: title.isEmpty ? url : title, url: url), at: 0) }
    }

    func remove(at offsets: IndexSet) { items.remove(atOffsets: offsets) }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode([Bookmark].self, from: data) else { return }
        items = decoded
    }
    private func save() {
        if let data = try? JSONEncoder().encode(items) { UserDefaults.standard.set(data, forKey: key) }
    }
}
