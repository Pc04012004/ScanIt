//
//  ContentView.swift
//  ScanIt
//
//  Created by Prasad Chede on 14/09/25.
//

// ContentView.swift
import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationView {
            List {
                NavigationLink(destination: ScanView()) {
                    Label("📷 Scan Document", systemImage: "camera")
                }

                NavigationLink(destination: NotesListView()) {
                    Label("📄 Export PDF", systemImage: "doc.richtext")
                }

                // 👉 Naya Feature yaha add
                NavigationLink(destination: StudyAssistantView()) {
                    Label("Ask Book Doubts 🤖", systemImage: "questionmark.circle")
                }
            }
            .navigationTitle("ScanIt")
        }
    }
}


