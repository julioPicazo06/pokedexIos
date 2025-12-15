import SwiftUI

struct PokemonDetailView: View {
    
    let name: String
    @State private var pokemon: PokemonDetail?
    @State private var isLoading = true
    @State private var errorMessage: String?
    
    var body: some View {
        VStack {
            if isLoading {
                ProgressView("Cargando \(name.capitalized)…")
            } else if let errorMessage {
                Text("Error: \(errorMessage)")
                    .foregroundColor(.red)
            } else if let pokemon = pokemon {
                
                VStack(spacing: 12) {
                    // Imagen
                    if let urlString = pokemon.sprites.front_default,
                       let url = URL(string: urlString) {
                        AsyncImage(url: url) { image in
                            image.resizable().scaledToFit()
                        } placeholder: {
                            ProgressView()
                        }
                        .frame(width: 150, height: 150)
                    }
                    
                    // Nombre
                    Text(pokemon.name.capitalized)
                        .font(.largeTitle)
                        .bold()
                    
                    // Tipos
                    HStack {
                        ForEach(pokemon.types, id: \.slot) { type in
                            Text(type.type.name.capitalized)
                                .padding(6)
                                .background(typeColor(type.type.name).opacity(0.2))
                                .foregroundColor(typeColor(type.type.name).opacity(0.9))
                                .cornerRadius(8)
                        }
                    }
                    
                    Divider()
                    
                    // Stats
                    VStack(alignment: .leading) {
                        Text("Stats").font(.title2).bold()
                        
                        ForEach(pokemon.stats, id: \.stat.name) { stat in
                            HStack {
                                Text(stat.stat.name.capitalized)
                                Spacer()
                                Text("\(stat.base_stat)")
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .padding()
                
            }
        }
        .navigationTitle(name.capitalized)
        .onAppear {
            fetchPokemonDetail()
        }
    }
    
    func fetchPokemonDetail() {
        let urlString = "https://pokeapi.co/api/v2/pokemon/\(name.lowercased())"
        guard let url = URL(string: urlString) else {
            errorMessage = "URL inválida"
            isLoading = false
            return
        }
        
        URLSession.shared.dataTask(with: url) { data, _, error in
            
            if let error = error {
                DispatchQueue.main.async {
                    errorMessage = error.localizedDescription
                    isLoading = false
                }
                return
            }
            
            guard let data = data else {
                DispatchQueue.main.async {
                    errorMessage = "No hay datos"
                    isLoading = false
                }
                return
            }
            
            do {
                let decoded = try JSONDecoder().decode(PokemonDetail.self, from: data)
                DispatchQueue.main.async {
                    self.pokemon = decoded
                    self.isLoading = false
                }
            } catch {
                DispatchQueue.main.async {
                    errorMessage = "Error al decodificar: \(error.localizedDescription)"
                    isLoading = false
                }
            }
            
        }.resume()
    }
    
    // Color base por tipo de Pokémon
    private func typeColor(_ type: String) -> Color {
        switch type.lowercased() {
        case "fire": return .red
        case "water": return .blue
        case "grass": return .green
        case "electric": return .yellow
        case "ice": return .cyan
        case "fighting": return .orange
        case "poison": return .purple
        case "ground": return .brown
        case "flying": return .teal
        case "psychic": return .pink
        case "bug": return .mint
        case "rock": return .gray
        case "ghost": return .indigo
        case "dragon": return .blue.opacity(0.7)
        case "dark": return .black
        case "steel": return .gray.opacity(0.7)
        case "fairy": return .pink.opacity(0.8)
        case "normal": return .secondary
        default: return .gray
        }
    }
}

