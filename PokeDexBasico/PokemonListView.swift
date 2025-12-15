import SwiftUI

struct PokemonListView : View {
    @State private var allPokemon: [PokemonListEntry] = []
    @State private var searchText = ""
    @State private var isLoading = true
    @State private var errorMessage : String?
    
    var filteredPokemon: [PokemonListEntry] {
        if searchText.isEmpty { return allPokemon }
        return allPokemon.filter { $0.name.contains(searchText.lowercased()) }
    }
    
    
    var body : some View {
        NavigationView {
            VStack {
                
                if isLoading {
                    ProgressView("Cargando todos los Pokemon ")
                        .padding()
                } else if let errorMessage {
                    Text("Error : \(errorMessage)")
                        .foregroundColor(.red)
                        .padding()
                } else {
                    TextField("Buscar Pokemon...: " , text: $searchText)
                        .textFieldStyle(.roundedBorder)
                        .padding(.horizontal)
                    
                    List(filteredPokemon) { pokemon in
                        NavigationLink(destination : PokemonDetailView(name : pokemon.name)){
                            Text(pokemon.name.capitalized)
                        }
                    }
                }
                
            }
            .navigationTitle("pokemon (Lista)")
            .onAppear{
                if allPokemon.isEmpty {
                    fetchedPokemon()
                }
            }
        }
    }
    
    
    func fetchedPokemon() -> Void{
        let  stringUrl: String = "https://pokeapi.co/api/v2/pokemon?limit=2000"
        guard let url = URL(string : stringUrl ) else {
            errorMessage = "URL invalida "
            isLoading = false
            return
        }
        
        
        URLSession.shared.dataTask(with : url) { data , response , error in
            // primero manejamos el error
            if let error = error {
                DispatchQueue.main.async {
                    errorMessage = error.localizedDescription
                }
                return
            }
            
            // una guarda por si la informacion no se encuentra
            guard let data = data else {
                DispatchQueue.main.async {
                    errorMessage = "No se recibio información"
                    isLoading = false
                }
                return
            }
            
            
            // si todo esta correcto decodificamos la info y la asignamos a allLkemon caso contrario mandamis un error
            do {
                let decoded = try JSONDecoder().decode(PokemonListResponse.self, from: data)
                               DispatchQueue.main.async {
                                   self.allPokemon = decoded.results
                                   self.isLoading = false
                               }
            }catch {
                DispatchQueue.main.async {
                    errorMessage = "Error de decodificación : \(error.localizedDescription)"
                    isLoading = false
                }
            }
            
        }.resume()
    }
}
