//
//  NotesListView.swift
//  ScanIt
//
//  Created by Prasad Chede on 14/09/25.
//

import SwiftUI

struct NotesListView: View {
    @EnvironmentObject var store: NoteStore
    @State private var showShare = false
    @State private var activityItems: [Any] = []
    
    var body: some View {
        NavigationView {
            List {
                ForEach(store.notes) { note in
                    NavigationLink(destination: NoteDetailView(note: note)) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(note.title).font(.headline)
                            Text(note.text.prefix(120) + (note.text.count > 120 ? "…" : ""))
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Text(DateFormatter.localizedString(from: note.createdAt, dateStyle: .short, timeStyle: .short))
                                .font(.caption)
                                .foregroundColor(.gray)
                        }.padding(.vertical, 6)
                    }
                }
                .onDelete(perform: delete)
            }
            .navigationTitle("Saved Notes")
            .toolbar {
                EditButton()
            }
        }
        .sheet(isPresented: $showShare) {
            ActivityView(activityItems: activityItems)
        }
    }
    
    private func delete(at offsets: IndexSet) {
        offsets.map { store.notes[$0] }.forEach { store.delete($0) }
    }
}
