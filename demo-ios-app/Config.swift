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
    
    static let clientID = "Nnp4Zi03RkU0c0NTX1FCOFBkcXA6MTpjaQ" // Set your Client ID here
    static let clientSecret = "G0wbQMA30syhogYdQQT9MAyGbqYg_A1TK0b3GUhd0ThVzAk_AZ" // Set your Client Secret here
    
    // MARK: - OAuth Configuration
    static let redirectURI = "demo-ios-app://oauth-callback"
    
    // MARK: - Helper
    static var isConfigured: Bool {
        return !clientID.isEmpty && !clientSecret.isEmpty
    }
}
