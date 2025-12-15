import Foundation

struct PokemonDetail : Codable {
    let id : Int
    let name : String
    let sprites : Sprites
    let stats : [StateElement]
    let types: [TypeElement]
    
    struct Sprites : Codable {
        let front_default : String?
    }
    
}


struct StateElement : Codable {
    let base_stat: Int
    let stat : StatName
}

struct StatName : Codable {
    let name : String
}

struct TypeElement : Codable {
    let slot : Int
    let type : TypeName
}

struct TypeName : Codable {
    let name : String
}

