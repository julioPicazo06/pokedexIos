import SwiftUI


struct ContentView : View {
    var body : some View {
        
        TabView {
            PokemonListView()
                .tabItem {
                    Image (systemName : "list.bullet")
                    Text("Lista")
                }.padding()
            
            PokemonGridView()
                .tabItem {
                    Image (systemName : "square.grid.2x2")
                    Text("Galeria")
                }
            
            PokemonFavoritesView()
                .tabItem {
                    Image (systemName : "star.fill")
                    Text("Favoritos")
                }
        }
    }
}



#Preview {
    ContentView()
}
