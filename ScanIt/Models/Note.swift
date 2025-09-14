//
//  Note.swift
//  ScanIt
//
//  Created by Prasad Chede on 14/09/25.
//
import Foundation

struct Note: Identifiable, Codable {
    let id: UUID
    var title: String
    var text: String
    var createdAt: Date
    /// We store only the PDF filename here (if we generated a PDF)
    var pdfFileName: String?
    
    init(id: UUID = UUID(), title: String = "", text: String = "", createdAt: Date = Date(), pdfFileName: String? = nil) {
        self.id = id
        self.title = title
        self.text = text
        self.createdAt = createdAt
        self.pdfFileName = pdfFileName
    }
}

