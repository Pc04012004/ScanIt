//
//  NoteStore.swift
//  ScanIt
//
//  Created by Prasad Chede on 14/09/25.
//

import SwiftUI
import Vision
import PDFKit
import UIKit

final class NoteStore: ObservableObject {
    @Published var notes: [Note] = []
    private let notesFileURL: URL
    
    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        self.notesFileURL = docs.appendingPathComponent("notes.json")
        load()
    }
    
    // MARK: - Persistence (simple JSON storage)
    func load() {
        do {
            let data = try Data(contentsOf: notesFileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let decoded = try decoder.decode([Note].self, from: data)
            self.notes = decoded.sorted { $0.createdAt > $1.createdAt }
        } catch {
            // No file yet -> start with empty
            self.notes = []
            //print("Load notes error:", error)
        }
    }
    
    func save() {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(notes)
            try data.write(to: notesFileURL, options: .atomic)
        } catch {
            print("Save notes error:", error)
        }
    }
    
    func add(_ note: Note) {
        notes.insert(note, at: 0)
        save()
    }
    
    func update(_ note: Note) {
        if let idx = notes.firstIndex(where: { $0.id == note.id }) {
            notes[idx] = note
            save()
        }
    }
    
    func delete(_ note: Note) {
        if let idx = notes.firstIndex(where: { $0.id == note.id }) {
            // remove associated PDF file if exists
            if let filename = notes[idx].pdfFileName {
                try? FileManager.default.removeItem(at: Self.documentsDirectory().appendingPathComponent(filename))
            }
            notes.remove(at: idx)
            save()
        }
    }
    
    // MARK: - OCR
    /// Recognize text from UIImage — returns recognized string in completion
    func performOCR(on image: UIImage, completion: @escaping (String) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            guard let cgImage = image.cgImage ?? CIContext().createCGImage(CIImage(image: image)!, from: CIImage(image: image)!.extent) else {
                DispatchQueue.main.async { completion("") }
                return
            }
            
            let request = VNRecognizeTextRequest { (req, err) in
                if let err = err {
                    print("Text recognition error:", err)
                    DispatchQueue.main.async { completion("") }
                    return
                }
                let observations = req.results as? [VNRecognizedTextObservation] ?? []
                var lines: [String] = []
                for obs in observations {
                    if let cand = obs.topCandidates(1).first {
                        lines.append(cand.string)
                    }
                }
                let final = lines.joined(separator: "\n")
                DispatchQueue.main.async {
                    completion(final)
                }
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                print("Failed perform OCR:", error)
                DispatchQueue.main.async { completion("") }
            }
        }
    }
    
    // MARK: - PDF generation & storage
    /// Generate PDF for a note and save it to documents; returns filename or nil
    func generatePDFFileName(for note: Note) -> String? {
        let filename = "Note-\(note.id.uuidString).pdf"
        let dest = Self.documentsDirectory().appendingPathComponent(filename)
        do {
            let _ = try PDFGenerator.createPDF(dataText: note.text, title: note.title, destURL: dest)
            return filename
        } catch {
            print("PDF generation error:", error)
            return nil
        }
    }
    
    func pdfURL(for note: Note) -> URL? {
        guard let filename = note.pdfFileName else { return nil }
        let url = Self.documentsDirectory().appendingPathComponent(filename)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }
    
    // MARK: - Helpers
    private static func documentsDirectory() -> URL {
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
}
