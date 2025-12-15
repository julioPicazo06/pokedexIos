import SwiftUI

struct PokemonGridView: View {
    
    @State private var allPokemon: [PokemonListEntry] = []
    @State private var pokemonImages: [String: URL] = [:] // name -> sprite URL listo para usar
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var searchText = ""
    @State private var fetchingNames: Set<String> = []
    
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
                                NavigationLink(destination: PokemonDetailView(name: pokemon.name)) {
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
                                // Cargamos la imagen solo cuando la celda aparece
                                .task {
                                    await fetchImage(for: pokemon.name)
                                }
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
        guard let url = URL(string: "https://pokeapi.co/api/v2/pokemon?limit=20000") else {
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
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Error al decodificar: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
            
        }.resume()
    }
    
    // Descargamos el sprite de un Pokémon concreto, bajo demanda
    func fetchImage(for name: String) async {
        // Evitamos solicitudes duplicadas
        if pokemonImages[name] != nil { return }
        if fetchingNames.contains(name) { return }
        
        // Si ya está cacheado en disco, úsalo y sal
        if let cachedURL = cachedSpriteURL(for: name) {
            await MainActor.run {
                pokemonImages[name] = cachedURL
            }
            return
        }
        
        await MainActor.run {
            fetchingNames.insert(name)
        }
        
        defer {
            Task { @MainActor in fetchingNames.remove(name) }
        }
        
        guard let url = URL(string: "https://pokeapi.co/api/v2/pokemon/\(name)") else { return }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let detail = try? JSONDecoder().decode(PokemonDetail.self, from: data),
               let sprite = detail.sprites.front_default,
               let spriteURL = URL(string: sprite) {
                
                var finalURL: URL? = cachedSpriteURL(for: name)
                
                if finalURL == nil {
                    // Descargamos el PNG y lo guardamos en caché
                    if let (imgData, _) = try? await URLSession.shared.data(from: spriteURL),
                       let stored = storeSpriteData(imgData, for: name) {
                        finalURL = stored
                    } else {
                        finalURL = spriteURL
                    }
                }
                
                await MainActor.run {
                    if let finalURL {
                        pokemonImages[name] = finalURL
                    }
                }
            }
        } catch {
            // Silenciamos el error por ahora, podrías loguearlo si quieres
            return
        }
    }
    
    // MARK: - Cache helpers
    private func spriteCacheDirectory() -> URL? {
        guard let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else {
            return nil
        }
        let dir = caches.appendingPathComponent("pokemon_sprites", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }
    
    private func cachedSpriteURL(for name: String) -> URL? {
        guard let dir = spriteCacheDirectory() else { return nil }
        let fileURL = dir.appendingPathComponent("\(name).png")
        return FileManager.default.fileExists(atPath: fileURL.path) ? fileURL : nil
    }
    
    private func storeSpriteData(_ data: Data, for name: String) -> URL? {
        guard let dir = spriteCacheDirectory() else { return nil }
        let fileURL = dir.appendingPathComponent("\(name).png")
        do {
            try data.write(to: fileURL, options: .atomic)
            return fileURL
        } catch {
            return nil
        }
    }
}
