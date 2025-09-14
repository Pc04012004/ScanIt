//
//  StudyAssistantView.swift
//  ScanIt
//
//  Created by Prasad Chede on 14/09/25.
//

import SwiftUI
import PDFKit

struct StudyAssistantView: View {
    @State private var pdfText: String = ""          // PDF se extract text
    @State private var question: String = ""         // User ka sawal
    @State private var answer: String = ""           // Gemini ka jawab
    @State private var showImporter = false          // File importer toggle
    @State private var isLoading = false             // Loading indicator
    @State private var importMessage: String = ""    // PDF import hone ka message

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                
                // 📂 Import Button
                Button {
                    showImporter = true
                } label: {
                    Label("PDF Import Karein", systemImage: "doc.text")
                        .font(.headline)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.accentColor)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }

                // Import ka message
                if !importMessage.isEmpty {
                    Text(importMessage)
                        .foregroundColor(importMessage.hasPrefix("✅") ? .green : .red)
                        .multilineTextAlignment(.center)
                        .padding()
                }

                // Sawal textfield
                TextField("Apna sawal yahan likhein...", text: $question)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding(.horizontal)
                
                // Gemini Button
                Button {
                    Task {
                        isLoading = true
                        answer = await askGemini(question: question, context: pdfText)
                        isLoading = false
                    }
                } label: {
                    if isLoading {
                        ProgressView("Jawab mil raha hai...")
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.blue)
                            .cornerRadius(10)
                    } else {
                        Text("Gemini se poochein 🤖")
                            .font(.headline)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(pdfText.isEmpty ? Color.gray : Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                }
                .disabled(pdfText.isEmpty || isLoading)
                
                // Answer box
                ScrollView {
                    Text(answer)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.systemGray6))
                        .cornerRadius(10)
                }
                .padding()
            }
            .navigationTitle("Pustak Doubt Assistant")
            .padding()
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.pdf , .jpeg]) { result in
                switch result {
                case .success(let url):
                    guard url.startAccessingSecurityScopedResource() else {
                        self.importMessage = "❌ PDF file ko access nahi kiya ja saka."
                        return
                    }
                    defer { url.stopAccessingSecurityScopedResource() }

                    if let pdfDoc = PDFDocument(url: url) {
                        var text = ""
                        for i in 0..<pdfDoc.pageCount {
                            if let page = pdfDoc.page(at: i),
                               let pageText = page.string {
                                text += pageText + "\n"
                            }
                        }
                        self.pdfText = text
                        self.importMessage = "✅ PDF text nikaal liya gaya hai aur Gemini ke liye taiyar hai."
                    } else {
                        self.importMessage = "❌ PDF ko padhne mein samasya aayi."
                    }
                case .failure(let error):
                    self.importMessage = "❌ PDF import error: \(error.localizedDescription)"
                    print("PDF import error: \(error.localizedDescription)")
                }
            }
        }
    }
    
    // MARK: - Gemini API Call
    func askGemini(question: String, context: String) async -> String {
        let apiKey = "AIzaSyCC1ZUTXcBC8_kDQPGZ2qRSeI6cHwIP_4E"
        guard !apiKey.isEmpty else {
            return "❌ API Key missing. Please provide your Gemini API key."
        }
        
        // ✅ Correct Model Name
        let endpoint = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=\(apiKey)")!
        
        let body: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": "Context:\n\(context.prefix(15000))\n\nQuestion: \(question)"]
                    ]
                ]
            ]
        ]
        
        do {
            let data = try JSONSerialization.data(withJSONObject: body)
            var request = URLRequest(url: endpoint)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = data
            
            let (respData, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                let status = httpResponse.statusCode
                let respString = String(data: respData, encoding: .utf8) ?? "No data"
                print("Gemini API Error - Status Code: \(status)")
                print("Response Data: \(respString)")
                
                if status == 400 {
                    return "❌ Invalid request. Check context or question."
                } else if status == 403 {
                    return "❌ API key invalid hai ya permission nahi hai."
                } else if status == 429 {
                    return "❌ API calls ki limit exceed ho gayi hai."
                } else {
                    return "❌ Server error: Status Code \(status)."
                }
            }
            
            if let json = try JSONSerialization.jsonObject(with: respData) as? [String: Any],
               let candidates = json["candidates"] as? [[String: Any]],
               let content = candidates.first?["content"] as? [String: Any],
               let parts = content["parts"] as? [[String: Any]],
               let text = parts.first?["text"] as? String {
                return text
            }
            return "⚠️ Koi jawab nahi mila."
        } catch {
            return "❌ Error: \(error.localizedDescription)"
        }
    }
}
