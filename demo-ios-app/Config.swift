//
//  Config.swift
//  demo-ios-app
//
//  Configuration file for X API credentials
//  IMPORTANT: Set your credentials here before building
//

import Foundation

struct Config {
    // MARK: - X API Credentials
    // Get these from: https://developer.twitter.com/en/portal/dashboard
    
    static let clientID = "" // Set your Client ID here
    static let clientSecret = "" // Set your Client Secret here
    
    // MARK: - OAuth Configuration
    static let redirectURI = "demo-ios-app://oauth-callback"
    
    // MARK: - Helper
    static var isConfigured: Bool {
        return !clientID.isEmpty && !clientSecret.isEmpty
    }
}
