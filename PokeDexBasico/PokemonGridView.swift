import SwiftUI

struct PokemonGridView: View {
    
    @State private var allPokemon: [PokemonListEntry] = []
    @State private var pokemonImages: [String: URL] = [:] // name -> sprite URL listo para usar
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var searchText = ""
    
    private var filteredPokemon: [PokemonListEntry] {
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return allPokemon
        }
        return allPokemon.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }
    
    var body: some View {
        NavigationView {
            VStack {
                if isLoading {
                    ProgressView("Cargando galería…")
                } else if let errorMessage {
                    VStack {
                        Text("Ocurrió un error:")
                            .font(.headline)
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else {
                    // Buscador rápido sobre la lista ya cargada
                    TextField("Buscar Pokémon…", text: $searchText)
                        .textFieldStyle(.roundedBorder)
                        .padding(.horizontal)
                        .padding(.top, 8)
                    
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 16) {
                            ForEach(filteredPokemon) { pokemon in
                                VStack {
                                    if let url = pokemonImages[pokemon.name] {
                                        AsyncImage(url: url) { img in
                                            img.resizable()
                                                .scaledToFit()
                                        } placeholder: {
                                            ProgressView()
                                        }
                                    } else {
                                        // Todavía no tenemos la imagen, mostramos un loader pequeño
                                        ProgressView()
                                    }
                                    
                                    Text(pokemon.name.capitalized)
                                        .font(.caption)
                                }
                                .frame(width: 100, height: 120)
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Pokémon (Galería)")
            .onAppear {
                if allPokemon.isEmpty {
                    fetchAllPokemon()
                }
            }
        }
    }
    
    // 1. Pedimos la lista de todos los Pokémon
    func fetchAllPokemon() {
        guard let url = URL(string: "https://pokeapi.co/api/v2/pokemon?limit=2000") else {
            DispatchQueue.main.async {
                self.errorMessage = "URL inválida"
                self.isLoading = false
            }
            return
        }
        
        URLSession.shared.dataTask(with: url) { data, response, error in
            
            if let error = error {
                DispatchQueue.main.async {
                    self.errorMessage = error.localizedDescription
                    self.isLoading = false
                }
                return
            }
            
            guard let data = data else {
                DispatchQueue.main.async {
                    self.errorMessage = "No hay datos"
                    self.isLoading = false
                }
                return
            }
            
            do {
                let decoded = try JSONDecoder().decode(PokemonListResponse.self, from: data)
                DispatchQueue.main.async {
                    self.allPokemon = decoded.results
                    self.isLoading = false     // ✅ Dejamos de mostrar el spinner general
                    self.startFetchingImages() // Y empezamos a descargar sprites
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Error al decodificar: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
            
        }.resume()
    }
    
    // 2. Iniciamos la descarga de imágenes (no bloquea la UI)
    func startFetchingImages() {
        Task {
            for pokemon in allPokemon.prefix(200) { // ⚠️ Por rendimiento, solo 200 primeros
                await fetchImage(for: pokemon.name)
            }
        }
    }
    
    // 3. Descargamos el sprite de un Pokémon concreto
    func fetchImage(for name: String) async {
        guard let url = URL(string: "https://pokeapi.co/api/v2/pokemon/\(name)") else { return }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let detail = try? JSONDecoder().decode(PokemonDetail.self, from: data),
               let sprite = detail.sprites.front_default,
               let spriteURL = URL(string: sprite) {
                await MainActor.run {
                    pokemonImages[name] = spriteURL
                }
            }
        } catch {
            // Silenciamos el error por ahora, podrías loguearlo si quieres
            return
        }
    }
}
