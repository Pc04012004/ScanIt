//
//  ScanView.swift
//  ScanIt
//
//  Created by Prasad Chede on 14/09/25.
//

import SwiftUI

struct ScanView: View {
    @EnvironmentObject var store: NoteStore
    @State private var showScanner = false
    @State private var scannedImages: [UIImage] = []
    @State private var recognizedText: String = ""
    @State private var titleText: String = ""
    @State private var isProcessing = false
    @State private var showActivity = false
    @State private var activityItems: [Any] = []
    
    var body: some View {
        NavigationView {
            VStack(spacing: 12) {
                if scannedImages.isEmpty {
                    Spacer()
                    Text("No scans yet")
                        .foregroundColor(.secondary)
                    Spacer()
                } else {
                    ScrollView(.horizontal) {
                        HStack {
                            ForEach(Array(scannedImages.enumerated()), id: \.offset) { idx, img in
                                Image(uiImage: img)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 150, height: 200)
                                    .cornerRadius(8)
                                    .shadow(radius: 2)
                            }
                        }.padding(.horizontal)
                    }.frame(height: 220)
                    
                    HStack {
                        TextField("Title (optional)", text: $titleText)
                            .textFieldStyle(.roundedBorder)
                    }.padding(.horizontal)
                    
                    TextEditor(text: $recognizedText)
                        .font(.system(size: 14))
                        .border(Color.secondary.opacity(0.3), width: 1)
                        .padding(.horizontal)
                        .frame(minHeight: 220)
                }
                
                if isProcessing {
                    ProgressView("Processing…")
                        .padding()
                }
                
                HStack {
                    Button(action: { showScanner = true }) {
                        Label("Scan", systemImage: "doc.text.viewfinder")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    
                    Button(action: { pickFromPhotos() }) {
                        Label("Import", systemImage: "photo")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }.padding(.horizontal)
                
                HStack {
                    Button(action: saveNote) {
                        Label("Save Note", systemImage: "tray.and.arrow.down")
                            .frame(maxWidth: .infinity)
                    }.disabled(recognizedText.isEmpty)
                    .buttonStyle(.bordered)
                    
                    Button(action: exportToPDF) {
                        Label("Export PDF", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }.disabled(recognizedText.isEmpty)
                    .buttonStyle(.bordered)
                }.padding([.horizontal, .bottom])
            }
            .navigationTitle("Scan & OCR")
        }
        .sheet(isPresented: $showScanner) {
            DocumentCameraView { images in
                self.showScanner = false
                guard !images.isEmpty else { return }
                self.scannedImages = images
                self.recognizedText = ""
                self.titleText = images.count == 1 ? "Scan \(DateFormatter.localizedString(from: Date(), dateStyle: .short, timeStyle: .short))" : "Scan \(images.count) pages"
                self.isProcessing = true
                // For simplicity, run OCR on all pages and join by two newlines
                var results: [String] = []
                let group = DispatchGroup()
                for img in images {
                    group.enter()
                    store.performOCR(on: img) { txt in
                        results.append(txt)
                        group.leave()
                    }
                }
                group.notify(queue: .main) {
                    self.recognizedText = results.joined(separator: "\n\n")
                    self.isProcessing = false
                }
            }
        }
        .sheet(isPresented: $showActivity) {
            ActivityView(activityItems: activityItems)
        }
    }
    
    // MARK: - Helpers
    private func saveNote() {
        var n = Note(title: titleText.isEmpty ? "Untitled Note" : titleText, text: recognizedText)
        // optionally generate pdf immediately
        if let filename = store.generatePDFFileName(for: n) {
            n.pdfFileName = filename
        }
        store.add(n)
        // reset
        scannedImages = []
        recognizedText = ""
        titleText = ""
    }
    
    private func exportToPDF() {
        let tempNote = Note(title: titleText.isEmpty ? "Untitled" : titleText, text: recognizedText)
        let filename = "Temp-\(UUID().uuidString).pdf"
        let dest = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(filename)
        do {
            let url = try PDFGenerator.createPDF(dataText: tempNote.text, title: tempNote.title, destURL: dest)
            activityItems = [url]
            showActivity = true
        } catch {
            print("Export PDF error:", error)
        }
    }
    
    private func pickFromPhotos() {
        // Quick convenience — open PHPicker is more general. For brevity we use UIImagePickerController for photo library.
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.delegate = UIImagePickerControllerWrapper.shared
        UIImagePickerControllerWrapper.shared.onFinishPicking = { images in
            if let first = images.first {
                self.scannedImages = images
                self.recognizedText = ""
                self.titleText = "Imported Image"
                self.isProcessing = true
                var results: [String] = []
                let group = DispatchGroup()
                for img in images {
                    group.enter()
                    store.performOCR(on: img) { txt in
                        results.append(txt)
                        group.leave()
                    }
                }
                group.notify(queue: .main) {
                    self.recognizedText = results.joined(separator: "\n\n")
                    self.isProcessing = false
                }
            }
        }
        UIApplication.shared.windows.first?.rootViewController?.present(picker, animated: true)
    }
}

// MARK: - UIImagePickerController wrapper single-instance (quick & dirty)
final class UIImagePickerControllerWrapper: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    static let shared = UIImagePickerControllerWrapper()
    var onFinishPicking: (([UIImage]) -> Void)?
    
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        var images: [UIImage] = []
        if let img = info[.originalImage] as? UIImage {
            images = [img]
        }
        picker.dismiss(animated: true) {
            self.onFinishPicking?(images)
            self.onFinishPicking = nil
        }
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
        onFinishPicking = nil
    }
}
