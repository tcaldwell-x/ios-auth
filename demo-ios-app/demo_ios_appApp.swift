//
//  demo_ios_appApp.swift
//  demo-ios-app
//
//  Created by Taylor Caldwell on 11/5/25.
//

import SwiftUI

@main
struct demo_ios_appApp: App {
    @ObservedObject var authManager = AuthManager.shared
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
                .onOpenURL { url in
                    // Handle OAuth callback
                    let fullURLString = url.absoluteString
                    print("🔍 [App Debug] ===== onOpenURL Called =====")
                    print("🔍 [App Debug] Full URL: \(fullURLString)")
                    print("🔍 [App Debug] URL scheme: \(url.scheme ?? "nil")")
                    print("🔍 [App Debug] URL host: \(url.host ?? "nil")")
                    print("🔍 [App Debug] URL path: \(url.path)")
                    print("🔍 [App Debug] URL query: \(url.query ?? "nil")")
                    
                    // Log all URL components
                    if let components = URLComponents(url: url, resolvingAgainstBaseURL: false) {
                        print("🔍 [App Debug] URL Components Breakdown:")
                        print("  - Scheme: \(components.scheme ?? "nil")")
                        print("  - User: \(components.user ?? "nil")")
                        print("  - Password: \(components.password != nil ? "***" : "nil")")
                        print("  - Host: \(components.host ?? "nil")")
                        print("  - Port: \(components.port?.description ?? "nil")")
                        print("  - Path: \(components.path)")
                        print("  - Query: \(components.query ?? "nil")")
                        print("  - Fragment: \(components.fragment ?? "nil")")
                        if let queryItems = components.queryItems {
                            print("  - Query Items (\(queryItems.count)):")
                            queryItems.forEach { item in
                                if item.name == "code" || item.name == "code_verifier" {
                                    print("    - \(item.name): \(String(item.value?.prefix(20) ?? ""))...")
                                } else {
                                    print("    - \(item.name): \(item.value ?? "nil")")
                                }
                            }
                        }
                    }
                    
                    if url.scheme == "demo-ios-app" {
                        print("✅ [App Debug] Scheme matches! Handling callback...")
                        authManager.handleOAuthCallback(url: url)
                    } else {
                        print("⚠️ [App Debug] Scheme mismatch. Expected 'demo-ios-app', got '\(url.scheme ?? "nil")'")
                        print("⚠️ [App Debug] This URL will not be processed as an OAuth callback.")
                        print("⚠️ [App Debug] If this is an error from X app, check the URL above for error parameters.")
                        
                        // Still store it for debugging purposes
                        authManager.lastCallbackURL = fullURLString
                    }
                    print("🔍 [App Debug] =====================================")
                }
        }
    }
}
