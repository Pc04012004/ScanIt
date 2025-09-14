//
//  ScanItApp.swift
//  ScanIt
//
//  Created by Prasad Chede on 14/09/25.
//

import SwiftUI

@main
struct NoteScannerApp: App {
    @StateObject private var store = NoteStore()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
    }
}
