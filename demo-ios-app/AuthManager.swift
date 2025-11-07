//
//  AuthManager.swift
//  demo-ios-app
//
//  Authentication state manager
//

import Foundation
import SwiftUI
import Combine
import AuthenticationServices

@MainActor
class AuthManager: ObservableObject {
    static let shared = AuthManager()
    
    @Published var isAuthenticated = false
    @Published var accessToken: String?
    @Published var refreshToken: String?
    @Published var currentUser: User?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let tokenKey = "access_token"
    private let refreshTokenKey = "refresh_token"
    private let userDefaults = UserDefaults.standard
    private var presentationContextProvider: WebAuthPresentationContextProvider?
    
    private init() {
        loadTokens()
    }
    
    // MARK: - Token Management
    
    func loadTokens() {
        if let token = userDefaults.string(forKey: tokenKey) {
            accessToken = token
            refreshToken = userDefaults.string(forKey: refreshTokenKey)
            isAuthenticated = true
            // Verify token by fetching user
            Task {
                await verifyAndLoadUser()
            }
        }
    }
    
    func saveTokens(accessToken: String, refreshToken: String?) {
        userDefaults.set(accessToken, forKey: tokenKey)
        if let refreshToken = refreshToken {
            userDefaults.set(refreshToken, forKey: refreshTokenKey)
        }
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.isAuthenticated = true
    }
    
    func clearTokens() {
        userDefaults.removeObject(forKey: tokenKey)
        userDefaults.removeObject(forKey: refreshTokenKey)
        accessToken = nil
        refreshToken = nil
        currentUser = nil
        isAuthenticated = false
    }
    
    // MARK: - Authentication Flow
    
    func handleOAuthCallback(url: URL) {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let queryItems = components.queryItems else {
            errorMessage = "Invalid callback URL"
            return
        }
        
        var code: String?
        var state: String?
        
        for item in queryItems {
            if item.name == "code" {
                code = item.value
            } else if item.name == "state" {
                state = item.value
            }
        }
        
        guard let code = code, let state = state else {
            errorMessage = "Missing code or state in callback"
            return
        }
        
        // Validate state
        guard OAuth2PKCE.shared.validateState(state) else {
            errorMessage = "Invalid state parameter"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        OAuth2PKCE.shared.exchangeCodeForToken(code: code) { [weak self] result in
            Task { @MainActor in
                self?.isLoading = false
                
                switch result {
                case .success(let token):
                    self?.saveTokens(accessToken: token.accessToken, refreshToken: token.refreshToken)
                    await self?.loadCurrentUser()
                    OAuth2PKCE.shared.clearPKCE()
                    
                case .failure(let error):
                    self?.errorMessage = "Authentication failed: \(error.localizedDescription)"
                }
            }
        }
    }
    
    func startLogin() {
        #if os(iOS) || os(visionOS)
        // Check if X app is installed and use deep link flow
        if canOpenXApp() {
            startDeepLinkFlow()
        } else {
            startWebFlow()
        }
        #else
        // macOS: Always use web flow
        startWebFlow()
        #endif
    }
    
    #if os(iOS) || os(visionOS)
    private func canOpenXApp() -> Bool {
        guard let twitterScheme = URL(string: "twitter://") else { return false }
        return UIApplication.shared.canOpenURL(twitterScheme)
    }
    
    private func startDeepLinkFlow() {
        guard let startFlowURL = OAuth2PKCE.shared.getStartFlowURL() else {
            errorMessage = "Failed to generate authorization URL"
            return
        }
        
        UIApplication.shared.open(startFlowURL) { [weak self] success in
            Task { @MainActor in
                if !success {
                    self?.errorMessage = "Failed to open X app. Falling back to web flow."
                    // Fallback to web flow
                    self?.startWebFlow()
                }
            }
        }
    }
    #endif
    
    private func startWebFlow() {
        guard let authURL = OAuth2PKCE.shared.getAuthorizationURL() else {
            errorMessage = "Failed to generate authorization URL"
            return
        }
        
        // Use ASWebAuthenticationSession for secure OAuth flow
        let session = ASWebAuthenticationSession(
            url: authURL,
            callbackURLScheme: "demo-ios-app"
        ) { [weak self] callbackURL, error in
            Task { @MainActor in
                if let error = error {
                    // User cancelled or error occurred
                    if let authError = error as? ASWebAuthenticationSessionError,
                       authError.code == .canceledLogin {
                        self?.errorMessage = "Authentication cancelled"
                    } else {
                        self?.errorMessage = "Authentication error: \(error.localizedDescription)"
                    }
                    return
                }
                
                guard let callbackURL = callbackURL else {
                    self?.errorMessage = "No callback URL received"
                    return
                }
                
                self?.handleOAuthCallback(url: callbackURL)
            }
        }
        
        // Enable ephemeral session for better privacy
        // Retain the provider to keep it alive during the session
        let provider = WebAuthPresentationContextProvider()
        self.presentationContextProvider = provider
        session.presentationContextProvider = provider
        session.prefersEphemeralWebBrowserSession = false // Set to true for private browsing
        
        session.start()
    }
    
    func logout() {
        clearTokens()
    }
    
    // MARK: - User Data
    
    func verifyAndLoadUser() async {
        guard let token = accessToken else { return }
        
        do {
            let user = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<User, Error>) in
                XAPIClient.shared.getCurrentUser(accessToken: token) { result in
                    continuation.resume(with: result)
                }
            }
            
            currentUser = user
        } catch {
            // Token might be invalid, clear it
            print("Failed to verify token: \(error)")
            clearTokens()
        }
    }
    
    func loadCurrentUser() async {
        guard let token = accessToken else { return }
        isLoading = true
        errorMessage = nil
        
        XAPIClient.shared.getCurrentUser(accessToken: token) { [weak self] result in
            Task { @MainActor in
                self?.isLoading = false
                switch result {
                case .success(let user):
                    self?.currentUser = user
                case .failure(let error):
                    self?.errorMessage = "Failed to load user: \(error.localizedDescription)"
                }
            }
        }
    }
    
    func refreshAccessTokenIfNeeded() async -> String? {
        guard let refreshToken = refreshToken else {
            return accessToken
        }
        
        return await withCheckedContinuation { continuation in
            OAuth2PKCE.shared.refreshToken(refreshToken: refreshToken) { [weak self] result in
                Task { @MainActor in
                    switch result {
                    case .success(let token):
                        self?.saveTokens(accessToken: token.accessToken, refreshToken: token.refreshToken)
                        continuation.resume(returning: token.accessToken)
                    case .failure:
                        // If refresh fails, user needs to login again
                        self?.clearTokens()
                        continuation.resume(returning: nil)
                    }
                }
            }
        }
    }
}
