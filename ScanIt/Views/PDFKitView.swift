//
//  PDFKitView.swift
//  ScanIt
//
//  Created by Prasad Chede on 14/09/25.
//

import SwiftUI
import PDFKit

struct PDFKitView: UIViewRepresentable {
    let url: URL
    
    func makeUIView(context: Context) -> PDFView {
        let v = PDFView()
        v.autoScales = true
        v.displayMode = .singlePageContinuous
        v.backgroundColor = .systemBackground
        if let doc = PDFDocument(url: url) {
            v.document = doc
        }
        return v
    }
    
    func updateUIView(_ uiView: PDFView, context: Context) {
        if uiView.document == nil, let doc = PDFDocument(url: url) {
            uiView.document = doc
        }
    }
}
