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
                    if url.scheme == "demo-ios-app" {
                        authManager.handleOAuthCallback(url: url)
                    }
                }
        }
    }
}
