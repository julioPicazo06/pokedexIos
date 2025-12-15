import Foundation

struct PokemonListResponse: Codable {
    let results: [PokemonListEntry]
}

struct PokemonListEntry: Codable, Identifiable {
    var id: String { name } // id estable para SwiftUI
    let name: String
    let url: String
}
