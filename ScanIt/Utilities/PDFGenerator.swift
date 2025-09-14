//
//  PDFGenerator.swift
//  ScanIt
//
//  Created by Prasad Chede on 14/09/25.
//

import UIKit

enum PDFGenerator {
    /// Creates PDF with given text and saves to destURL. Returns destURL on success.
    static func createPDF(dataText: String, title: String, destURL: URL) throws -> URL {
        // A4 size in points (72 dpi)
        let pageWidth: CGFloat = 595.0
        let pageHeight: CGFloat = 842.0
        let margin: CGFloat = 36.0
        
        let format = UIGraphicsPDFRendererFormat()
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight), format: format)
        
        let attributedText = NSMutableAttributedString()
        
        let titleAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 20, weight: .bold)
        ]
        let bodyAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12)
        ]
        let dateAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 10),
            .foregroundColor: UIColor.darkGray
        ]
        
        attributedText.append(NSAttributedString(string: title + "\n\n", attributes: titleAttr))
        let dateString = DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .short)
        attributedText.append(NSAttributedString(string: "\(dateString)\n\n", attributes: dateAttr))
        attributedText.append(NSAttributedString(string: dataText, attributes: bodyAttr))
        
        let data = renderer.pdfData { context in
            context.beginPage()
            
            let textRect = CGRect(x: margin, y: margin, width: pageWidth - 2*margin, height: pageHeight - 2*margin)
            
            // Draw text using NSLayoutManager / NSTextStorage for automatic wrapping
            let textStorage = NSTextStorage(attributedString: attributedText)
            let textContainer = NSTextContainer(size: textRect.size)
            let layoutManager = NSLayoutManager()
            layoutManager.addTextContainer(textContainer)
            textStorage.addLayoutManager(layoutManager)
            
            let range = NSRange(location: 0, length: layoutManager.numberOfGlyphs)
            layoutManager.drawBackground(forGlyphRange: range, at: CGPoint(x: textRect.minX, y: textRect.minY))
            layoutManager.drawGlyphs(forGlyphRange: range, at: CGPoint(x: textRect.minX, y: textRect.minY))
        }
        
        try data.write(to: destURL, options: .atomic)
        return destURL
    }
}
