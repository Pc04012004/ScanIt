//
//  NoteDetailView.swift
//  ScanIt
//
//  Created by Prasad Chede on 14/09/25.
//

import SwiftUI
import PDFKit

struct NoteDetailView: View {
    @EnvironmentObject var store: NoteStore
    @Environment(\.presentationMode) var presentationMode
    @State var note: Note
    @State private var showPDFPreview = false
    @State private var showShare = false
    @State private var activityItems: [Any] = []
    @State private var isGeneratingPDF = false
    
    var body: some View {
        VStack {
            TextField("Title", text: $note.title)
                .textFieldStyle(.roundedBorder)
                .padding()
            
            TextEditor(text: $note.text)
                .padding(.horizontal)
                .frame(minHeight: 300)
                .border(Color.secondary.opacity(0.3), width: 1)
            
            HStack {
                Button(action: save) {
                    Label("Save", systemImage: "tray.and.arrow.down")
                        .frame(maxWidth: .infinity)
                }.buttonStyle(.borderedProminent)
                
                Button(action: generatePDF) {
                    Label("Generate PDF", systemImage: "doc.richtext")
                        .frame(maxWidth: .infinity)
                }.buttonStyle(.bordered)
            }.padding()
            
            HStack {
                Button(action: sharePDF) {
                    Label("Share PDF", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }.buttonStyle(.bordered)
                Button(role: .destructive, action: delete) {
                    Label("Delete", systemImage: "trash")
                        .frame(maxWidth: .infinity)
                }.buttonStyle(.bordered)
            }.padding(.horizontal)
            
            Spacer()
        }
        .navigationTitle("Note")
        .sheet(isPresented: $showPDFPreview) {
            if let url = store.pdfURL(for: note) {
                PDFKitView(url: url)
            } else {
                Text("No PDF available")
            }
        }
        .sheet(isPresented: $showShare) {
            ActivityView(activityItems: activityItems)
        }
    }
    
    private func save() {
        store.update(note)
    }
    
    private func delete() {
        store.delete(note)
        presentationMode.wrappedValue.dismiss()
    }
    
    private func generatePDF() {
        isGeneratingPDF = true
        var mutable = note
        if let filename = store.generatePDFFileName(for: mutable) {
            mutable.pdfFileName = filename
            note = mutable
            store.update(mutable)
            showPDFPreview = true
        }
        isGeneratingPDF = false
    }
    
    private func sharePDF() {
        if let url = store.pdfURL(for: note) {
            activityItems = [url]
            showShare = true
        } else {
            // try to generate a temporary PDF and share
            do {
                let filename = "TempShare-\(UUID().uuidString).pdf"
                let dest = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(filename)
                let url = try PDFGenerator.createPDF(dataText: note.text, title: note.title, destURL: dest)
                activityItems = [url]
                showShare = true
            } catch {
                print("Error generating temp PDF:", error)
            }
        }
    }
}
