//
//  OAuth2PKCE.swift
//  demo-ios-app
//
//  OAuth2.0 PKCE implementation for X (Twitter) authentication
//

import Foundation
import CryptoKit

class OAuth2PKCE {
    static let shared = OAuth2PKCE()
    
    // X API OAuth endpoints
    private let authorizeURL = "https://twitter.com/i/oauth2/authorize"
    private let startFlowURL = "https://twitter.com/i/oauth2_start_flow" // iOS deep link flow - try twitter.com instead of x.com
    private let tokenURL = "https://api.twitter.com/2/oauth2/token"
    private var redirectURI: String { Config.redirectURI }
    
    private var codeVerifier: String?
    private var codeChallenge: String?
    private var state: String?
    
    private init() {}
    
    // MARK: - PKCE Code Generation
    
    func generateCodeVerifier() -> String {
        var buffer = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, buffer.count, &buffer)
        let verifier = Data(buffer).base64URLEncodedString()
        self.codeVerifier = verifier
        return verifier
    }
    
    func generateCodeChallenge(verifier: String) -> String {
        let data = verifier.data(using: String.Encoding.utf8)!
        let digest = SHA256.hash(data: data)
        let challenge = Data(digest).base64URLEncodedString()
        self.codeChallenge = challenge
        return challenge
    }
    
    func generateState() -> String {
        var buffer = [UInt8](repeating: 0, count: 16)
        _ = SecRandomCopyBytes(kSecRandomDefault, buffer.count, &buffer)
        let state = Data(buffer).base64URLEncodedString()
        self.state = state
        return state
    }
    
    // MARK: - Authorization URL
    
    func getAuthorizationURL() -> URL? {
        guard Config.isConfigured else {
            print("❌ [OAuth Debug] Error: Client ID and Secret not configured. Please set them in Config.swift")
            return nil
        }
        
        let verifier = generateCodeVerifier()
        let challenge = generateCodeChallenge(verifier: verifier)
        let state = generateState()
        
        print("🔍 [OAuth Debug] ===== Starting Web Flow =====")
        print("🔍 [OAuth Debug] Client ID: \(Config.clientID)")
        print("🔍 [OAuth Debug] Redirect URI: \(redirectURI)")
        print("🔍 [OAuth Debug] Scopes: tweet.read users.read offline.access")
        print("🔍 [OAuth Debug] State: \(state)")
        
        // Manually encode redirect_uri - URLComponents doesn't encode :// in query params by default
        var allowedChars = CharacterSet.urlQueryAllowed
        allowedChars.remove(charactersIn: ":/") // Remove : and / so they get encoded
        let encodedRedirectURI = redirectURI.addingPercentEncoding(withAllowedCharacters: allowedChars) ?? redirectURI
        
        // Build query string manually to have full control over encoding
        // Use strict encoding similar to encodeURIComponent in the middleware
        // Only allow: A-Z a-z 0-9 - _ . ! ~ * ' ( ) and encode everything else
        var strictAllowedChars = CharacterSet.alphanumerics
        strictAllowedChars.insert(charactersIn: "-_.!~*'()")
        
        func strictEncode(_ value: String) -> String {
            return value.addingPercentEncoding(withAllowedCharacters: strictAllowedChars) ?? value
        }
        
        // Encode values with strict encoding (keys don't need encoding as they're simple ASCII)
        // This matches the middleware's encodeURIComponent behavior for values
        var components = URLComponents(string: authorizeURL)
        var queryParts: [String] = []
        queryParts.append("response_type=\(strictEncode("code"))")
        queryParts.append("client_id=\(strictEncode(Config.clientID))")
        queryParts.append("redirect_uri=\(encodedRedirectURI)")
        queryParts.append("scope=\(strictEncode("tweet.read users.read offline.access"))")
        queryParts.append("state=\(strictEncode(state))")
        queryParts.append("code_challenge=\(strictEncode(challenge))")
        queryParts.append("code_challenge_method=\(strictEncode("S256"))")
        
        components?.percentEncodedQuery = queryParts.joined(separator: "&")
        
        guard let finalURL = components?.url else {
            print("❌ [OAuth Debug] Failed to create URL from components")
            return nil
        }
        
        print("🔍 [OAuth Debug] Full OAuth URL: \(finalURL.absoluteString)")
        print("🔍 [OAuth Debug] ======================================")
        
        return finalURL
    }
    
    // MARK: - Deep Link Flow (iOS X App)
    
    func getStartFlowURL() -> URL? {
        guard Config.isConfigured else {
            print("❌ [OAuth Debug] Error: Client ID and Secret not configured. Please set them in Config.swift")
            return nil
        }
        
        let verifier = generateCodeVerifier()
        let challenge = generateCodeChallenge(verifier: verifier)
        let state = generateState()
        
        print("🔍 [OAuth Debug] ===== Starting Deep Link Flow =====")
        print("🔍 [OAuth Debug] Client ID: \(Config.clientID)")
        print("🔍 [OAuth Debug] Redirect URI: \(redirectURI)")
        print("🔍 [OAuth Debug] Scopes: tweet.read users.read offline.access")
        print("🔍 [OAuth Debug] State: \(state)")
        print("🔍 [OAuth Debug] Code Challenge (first 20 chars): \(String(challenge.prefix(20)))...")
        
        // Manually encode redirect_uri - URLComponents doesn't encode :// in query params by default
        // We need to encode it ourselves, but avoid double-encoding
        var allowedChars = CharacterSet.urlQueryAllowed
        allowedChars.remove(charactersIn: ":/") // Remove : and / so they get encoded
        let encodedRedirectURI = redirectURI.addingPercentEncoding(withAllowedCharacters: allowedChars) ?? redirectURI
        
        // Build query items - use percentEncodedQueryItems to prevent double-encoding
        var components = URLComponents(string: startFlowURL)
        
        // Build query string manually to have full control over encoding
        // Match the exact parameter order from web flow (which works)
        // Use strict encoding similar to encodeURIComponent in the middleware
        // Only allow: A-Z a-z 0-9 - _ . ! ~ * ' ( ) and encode everything else
        var strictAllowedChars = CharacterSet.alphanumerics
        strictAllowedChars.insert(charactersIn: "-_.!~*'()")
        
        func strictEncode(_ value: String) -> String {
            return value.addingPercentEncoding(withAllowedCharacters: strictAllowedChars) ?? value
        }
        
        // Encode values with strict encoding (keys don't need encoding as they're simple ASCII)
        // This matches the middleware's encodeURIComponent behavior for values
        var queryParts: [String] = []
        queryParts.append("response_type=\(strictEncode("code"))")
        queryParts.append("client_id=\(strictEncode(Config.clientID))")
        queryParts.append("redirect_uri=\(encodedRedirectURI)")
        queryParts.append("scope=\(strictEncode("tweet.read users.read offline.access"))")
        queryParts.append("state=\(strictEncode(state))")
        queryParts.append("code_challenge=\(strictEncode(challenge))")
        queryParts.append("code_challenge_method=\(strictEncode("S256"))")
        
        components?.percentEncodedQuery = queryParts.joined(separator: "&")
        
        // Log the redirect_uri encoding for debugging
        print("🔍 [OAuth Debug] Redirect URI (raw): \(redirectURI)")
        print("🔍 [OAuth Debug] Redirect URI (should be encoded as): demo-ios-app%3A%2F%2Foauth-callback")
        
        guard let finalURL = components?.url else {
            print("❌ [OAuth Debug] Failed to create URL from components")
            return nil
        }
        
        // Log the actual URL string to verify encoding
        let urlString = finalURL.absoluteString
        print("🔍 [OAuth Debug] Redirect URI in final URL string: ", terminator: "")
        if let redirectRange = urlString.range(of: "redirect_uri=") {
            let afterRedirect = String(urlString[redirectRange.upperBound...])
            if let endRange = afterRedirect.range(of: "&") {
                let redirectValue = String(afterRedirect[..<endRange.lowerBound])
                print(redirectValue)
            } else {
                print(afterRedirect)
            }
        } else {
            print("not found")
        }
        
        print("🔍 [OAuth Debug] Full OAuth URL: \(urlString)")
        
        // Detailed breakdown for debugging middleware issues
        print("🔍 [OAuth Debug] ===== URL Breakdown for Middleware =====")
        print("🔍 [OAuth Debug] Base URL: \(startFlowURL)")
        print("🔍 [OAuth Debug] Query String (raw): \(queryParts.joined(separator: "&"))")
        print("🔍 [OAuth Debug] Query String (percent-encoded): \(components?.percentEncodedQuery ?? "nil")")
        print("🔍 [OAuth Debug] ======================================")
        
        return finalURL
    }
    
    // MARK: - Token Exchange
    
    func exchangeCodeForToken(code: String, completion: @escaping (Result<OAuthToken, Error>) -> Void) {
        guard let verifier = codeVerifier else {
            print("❌ [OAuth Debug] Missing code verifier")
            completion(.failure(OAuthError.missingCodeVerifier))
            return
        }
        
        guard let url = URL(string: tokenURL) else {
            print("❌ [OAuth Debug] Invalid token URL")
            completion(.failure(OAuthError.invalidURL))
            return
        }
        
        print("🔍 [OAuth Debug] ===== Exchanging Code for Token =====")
        print("🔍 [OAuth Debug] Token URL: \(tokenURL)")
        print("🔍 [OAuth Debug] Redirect URI: \(redirectURI)")
        print("🔍 [OAuth Debug] Code (first 20 chars): \(String(code.prefix(20)))...")
        
        let credentials = "\(Config.clientID):\(Config.clientSecret)".data(using: String.Encoding.utf8)?.base64EncodedString() ?? ""
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("Basic \(credentials)", forHTTPHeaderField: "Authorization")
        
        let parameters = [
            "code": code,
            "grant_type": "authorization_code",
            "client_id": Config.clientID,
            "redirect_uri": redirectURI,
            "code_verifier": verifier
        ]
        
        let bodyString = parameters.map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: CharacterSet.urlQueryAllowed) ?? "")" }
            .joined(separator: "&")
        request.httpBody = bodyString.data(using: String.Encoding.utf8)
        
        print("🔍 [OAuth Debug] Request body parameters:")
        parameters.forEach { key, value in
            if key == "code_verifier" {
                print("  - \(key): \(String(value.prefix(20)))...")
            } else {
                print("  - \(key): \(value)")
            }
        }
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("❌ [OAuth Debug] Network error: \(error.localizedDescription)")
                completion(.failure(error))
                return
            }
            
            if let httpResponse = response as? HTTPURLResponse {
                print("🔍 [OAuth Debug] HTTP Status: \(httpResponse.statusCode)")
                if !(200...299).contains(httpResponse.statusCode) {
                    print("❌ [OAuth Debug] HTTP Error Status: \(httpResponse.statusCode)")
                }
            }
            
            guard let data = data else {
                print("❌ [OAuth Debug] No data in response")
                completion(.failure(OAuthError.noData))
                return
            }
            
            if let jsonString = String(data: data, encoding: String.Encoding.utf8) {
                print("🔍 [OAuth Debug] Response: \(jsonString)")
            }
            
            do {
                let decoder = JSONDecoder()
                let token = try decoder.decode(OAuthToken.self, from: data)
                print("✅ [OAuth Debug] Token exchange successful!")
                completion(.success(token))
            } catch {
                print("❌ [OAuth Debug] Token decode error: \(error)")
                if let jsonString = String(data: data, encoding: String.Encoding.utf8) {
                    print("❌ [OAuth Debug] Response body: \(jsonString)")
                }
                completion(.failure(error))
            }
        }.resume()
    }
    
    func refreshToken(refreshToken: String, completion: @escaping (Result<OAuthToken, Error>) -> Void) {
        guard let url = URL(string: tokenURL) else {
            completion(.failure(OAuthError.invalidURL))
            return
        }
        
        let credentials = "\(Config.clientID):\(Config.clientSecret)".data(using: String.Encoding.utf8)?.base64EncodedString() ?? ""
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("Basic \(credentials)", forHTTPHeaderField: "Authorization")
        
        let parameters = [
            "refresh_token": refreshToken,
            "grant_type": "refresh_token",
            "client_id": Config.clientID
        ]
        
        let bodyString = parameters.map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: CharacterSet.urlQueryAllowed) ?? "")" }
            .joined(separator: "&")
        request.httpBody = bodyString.data(using: String.Encoding.utf8)
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(OAuthError.noData))
                return
            }
            
            do {
                let token = try JSONDecoder().decode(OAuthToken.self, from: data)
                completion(.success(token))
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }
    
    func validateState(_ receivedState: String) -> Bool {
        return receivedState == state
    }
    
    func clearPKCE() {
        codeVerifier = nil
        codeChallenge = nil
        state = nil
    }
}

// MARK: - Supporting Types

nonisolated struct OAuthToken: Codable {
    let accessToken: String
    let refreshToken: String?
    let tokenType: String
    let expiresIn: Int?
    let scope: String?
    
    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case tokenType = "token_type"
        case expiresIn = "expires_in"
        case scope
    }
}

enum OAuthError: Error {
    case missingCodeVerifier
    case invalidURL
    case noData
    case invalidState
    case authenticationFailed
}

// MARK: - Base64 URL Encoding Extension

extension Data {
    func base64URLEncodedString() -> String {
        return base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
            .trimmingCharacters(in: .whitespaces)
    }
}
