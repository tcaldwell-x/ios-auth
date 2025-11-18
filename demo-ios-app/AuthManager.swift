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
    @Published var lastOpenedURL: String? // For debugging deep link URLs
    @Published var lastCallbackURL: String? // For debugging callback URLs
    
    private let tokenKey = "access_token"
    private let refreshTokenKey = "refresh_token"
    private let userDefaults = UserDefaults.standard
    private var presentationContextProvider: WebAuthPresentationContextProvider?
    private var deepLinkTimeoutTask: Task<Void, Never>? // For timeout detection
    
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
        // Cancel timeout task since we got a callback
        deepLinkTimeoutTask?.cancel()
        deepLinkTimeoutTask = nil
        
        let fullURLString = url.absoluteString
        lastCallbackURL = fullURLString
        
        print("🔍 [Auth Debug] ===== OAuth Callback Received =====")
        print("🔍 [Auth Debug] Full callback URL: \(fullURLString)")
        print("🔍 [Auth Debug] URL scheme: \(url.scheme ?? "nil")")
        print("🔍 [Auth Debug] URL host: \(url.host ?? "nil")")
        print("🔍 [Auth Debug] URL path: \(url.path)")
        print("🔍 [Auth Debug] URL query: \(url.query ?? "nil")")
        
        // Log all URL components for debugging
        if let components = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            print("🔍 [Auth Debug] Full URL breakdown:")
            print("  - Scheme: \(components.scheme ?? "nil")")
            print("  - Host: \(components.host ?? "nil")")
            print("  - Path: \(components.path)")
            print("  - Query: \(components.query ?? "nil")")
            print("  - Fragment: \(components.fragment ?? "nil")")
        }
        
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        guard let queryItems = components?.queryItems else {
            let error = "Invalid callback URL"
            print("❌ [Auth Debug] \(error)")
            print("❌ [Auth Debug] URL components: \(components?.description ?? "nil")")
            errorMessage = error
            return
        }
        
        print("🔍 [Auth Debug] Query items:")
        queryItems.forEach { item in
            if item.name == "code" {
                print("  - \(item.name): \(String(item.value?.prefix(20) ?? ""))...")
            } else {
                print("  - \(item.name): \(item.value ?? "nil")")
            }
        }
        
        var code: String?
        var state: String?
        var error: String?
        var errorDescription: String?
        
        for item in queryItems {
            if item.name == "code" {
                code = item.value
            } else if item.name == "state" {
                state = item.value
            } else if item.name == "error" {
                error = item.value
            } else if item.name == "error_description" {
                errorDescription = item.value
            }
        }
        
        // Check for OAuth errors first
        if let error = error {
            let errorMsg = "OAuth error: \(error)" + (errorDescription.map { " - \($0)" } ?? "")
            print("❌ [Auth Debug] ===== OAuth Error Detected =====")
            print("❌ [Auth Debug] Error: \(error)")
            print("❌ [Auth Debug] Error Description: \(errorDescription ?? "nil")")
            print("❌ [Auth Debug] Full Error URL: \(fullURLString)")
            print("❌ [Auth Debug] =====================================")
            errorMessage = errorMsg + "\n\nFull URL: \(fullURLString)"
            return
        }
        
        guard let code = code, let state = state else {
            let errorMsg = "Missing code or state in callback. Code: \(code != nil ? "present" : "missing"), State: \(state != nil ? "present" : "missing")"
            print("❌ [Auth Debug] \(errorMsg)")
            errorMessage = errorMsg
            return
        }
        
        print("🔍 [Auth Debug] Code received: \(String(code.prefix(20)))...")
        print("🔍 [Auth Debug] State received: \(state)")
        
        // Validate state
        guard OAuth2PKCE.shared.validateState(state) else {
            let errorMsg = "Invalid state parameter. Received: \(state)"
            print("❌ [Auth Debug] \(errorMsg)")
            errorMessage = errorMsg
            return
        }
        
        print("✅ [Auth Debug] State validation passed")
        isLoading = true
        errorMessage = nil
        
        OAuth2PKCE.shared.exchangeCodeForToken(code: code) { [weak self] result in
            Task { @MainActor in
                self?.isLoading = false
                
                switch result {
                case .success(let token):
                    print("✅ [Auth Debug] Token exchange successful!")
                    self?.saveTokens(accessToken: token.accessToken, refreshToken: token.refreshToken)
                    await self?.loadCurrentUser()
                    OAuth2PKCE.shared.clearPKCE()
                    
                case .failure(let error):
                    let errorMsg = "Authentication failed: \(error.localizedDescription)"
                    print("❌ [Auth Debug] \(errorMsg)")
                    self?.errorMessage = errorMsg
                }
            }
        }
    }
    
    func startLogin(forceWebFlow: Bool = false) {
        // Cancel any existing timeout
        deepLinkTimeoutTask?.cancel()
        deepLinkTimeoutTask = nil
        
        // Clear previous URLs
        lastOpenedURL = nil
        lastCallbackURL = nil
        errorMessage = nil
        
        #if os(iOS) || os(visionOS)
        // Check if X app is installed and use deep link flow (unless forced to web flow)
        if forceWebFlow {
            print("🔍 [Auth Debug] Forcing web flow (testing mode)")
            startWebFlow()
        } else if canOpenXApp() {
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
        print("🔍 [Auth Debug] Starting deep link flow (X app)")
        guard let startFlowURL = OAuth2PKCE.shared.getStartFlowURL() else {
            let error = "Failed to generate authorization URL"
            print("❌ [Auth Debug] \(error)")
            errorMessage = error
            lastOpenedURL = nil
            return
        }
        
        let urlString = startFlowURL.absoluteString
        lastOpenedURL = urlString
        
        print("🔍 [Auth Debug] ===== Deep Link URL Details =====")
        print("🔍 [Auth Debug] Full URL: \(urlString)")
        print("🔍 [Auth Debug] URL Length: \(urlString.count) characters")
        
        // Log URL components for debugging
        if let components = URLComponents(url: startFlowURL, resolvingAgainstBaseURL: false) {
            print("🔍 [Auth Debug] URL Components:")
            print("  - Scheme: \(components.scheme ?? "nil")")
            print("  - Host: \(components.host ?? "nil")")
            print("  - Path: \(components.path)")
            print("  - Query Items Count: \(components.queryItems?.count ?? 0)")
            if let queryItems = components.queryItems {
                print("  - Query Items:")
                queryItems.forEach { item in
                    if item.name == "code_challenge" {
                        print("    - \(item.name): \(String(item.value?.prefix(20) ?? ""))...")
                    } else {
                        print("    - \(item.name): \(item.value ?? "nil")")
                    }
                }
            }
        }
        print("🔍 [Auth Debug] =====================================")
        
        print("🔍 [Auth Debug] Opening URL: \(urlString)")
        
        // Log the exact URL that will be sent to the middleware
        print("🔍 [Auth Debug] ===== URL Being Sent to Middleware =====")
        print("🔍 [Auth Debug] This URL will be opened in X app:")
        print("🔍 [Auth Debug] \(urlString)")
        print("🔍 [Auth Debug]")
        print("🔍 [Auth Debug] The middleware should receive:")
        if let components = URLComponents(url: startFlowURL, resolvingAgainstBaseURL: false),
           let queryItems = components.queryItems {
            print("🔍 [Auth Debug]   - client_id: \(queryItems.first(where: { $0.name == "client_id" })?.value ?? "NOT FOUND")")
            print("🔍 [Auth Debug]   - redirect_uri: \(queryItems.first(where: { $0.name == "redirect_uri" })?.value ?? "NOT FOUND")")
        }
        print("🔍 [Auth Debug] ======================================")
        
        UIApplication.shared.open(startFlowURL) { [weak self] success in
            Task { @MainActor in
                if !success {
                    let error = "Failed to open X app. Falling back to web flow."
                    print("❌ [Auth Debug] \(error)")
                    print("❌ [Auth Debug] URL that failed: \(urlString)")
                    self?.errorMessage = error
                    // Fallback to web flow
                    self?.startWebFlow()
                } else {
                    print("✅ [Auth Debug] Successfully opened X app")
                    print("✅ [Auth Debug] Waiting for callback...")
                    
                    // Set up timeout to detect if callback never comes back
                    self?.deepLinkTimeoutTask = Task {
                        try? await Task.sleep(nanoseconds: 60_000_000_000) // 60 seconds
                        
                        // Check if we're still waiting (task wasn't cancelled)
                        if !Task.isCancelled {
                            await MainActor.run {
                                if self?.isLoading == true {
                                    let timeoutError = """
                                    No callback received from X app after 60 seconds.
                                    
                                    Debugging oauth2_start_flow endpoint:
                                    - URL opened: \(urlString)
                                    - Endpoint: https://twitter.com/i/oauth2_start_flow
                                    - Client ID: \(Config.clientID)
                                    - Parameters match working web flow
                                    - Redirect URI properly encoded: demo-ios-app%3A%2F%2Foauth-callback
                                    
                                    ⚠️ LIKELY ISSUE: App whitelisting
                                    The oauth2_start_flow middleware checks if your client_id is whitelisted.
                                    Your Client ID may not be in the ALLOWED_APP_IDS list.
                                    
                                    If you see "Something went wrong" in X app, the middleware likely:
                                    1. Checked your client_id against ALLOWED_APP_IDS
                                    2. Found it's not whitelisted
                                    3. Redirected to "/" (error page) instead of the OAuth flow
                                    
                                    Solutions:
                                    1. Request whitelisting from X/Twitter for your client_id
                                    2. Enable decider flag: allow_all_oauth2_mobile_redirect
                                    3. Use web flow (which bypasses this middleware)
                                    
                                    Check the Deep Link URL in Debug Info for full details.
                                    """
                                    print("⏱️ [Auth Debug] Timeout: No callback received")
                                    print("⏱️ [Auth Debug] \(timeoutError)")
                                    self?.errorMessage = timeoutError
                                    self?.isLoading = false
                                }
                            }
                        }
                    }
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
