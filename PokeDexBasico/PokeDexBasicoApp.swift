//
//  PokeDexBasicoApp.swift
//  PokeDexBasico
//
//  Created by julio picazo on 08/12/25.
//

import SwiftUI
import CoreData

@main
struct PokeDexBasicoApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
