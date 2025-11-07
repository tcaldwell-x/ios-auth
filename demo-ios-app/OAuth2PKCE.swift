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
    private let startFlowURL = "https://x.com/i/oauth2_start_flow" // iOS deep link flow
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
            print("Error: Client ID and Secret not configured. Please set them in Config.swift")
            return nil
        }
        
        let verifier = generateCodeVerifier()
        let challenge = generateCodeChallenge(verifier: verifier)
        let state = generateState()
        
        var components = URLComponents(string: authorizeURL)
        components?.queryItems = [
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "client_id", value: Config.clientID),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "scope", value: "tweet.read users.read offline.access"),
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "code_challenge_method", value: "S256")
        ]
        
        return components?.url
    }
    
    // MARK: - Deep Link Flow (iOS X App)
    
    func getStartFlowURL() -> URL? {
        guard Config.isConfigured else {
            print("Error: Client ID and Secret not configured. Please set them in Config.swift")
            return nil
        }
        
        let verifier = generateCodeVerifier()
        let challenge = generateCodeChallenge(verifier: verifier)
        let state = generateState()
        
        var components = URLComponents(string: startFlowURL)
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: Config.clientID),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: "tweet.read users.read offline.access"),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "code_challenge_method", value: "S256")
        ]
        
        return components?.url
    }
    
    // MARK: - Token Exchange
    
    func exchangeCodeForToken(code: String, completion: @escaping (Result<OAuthToken, Error>) -> Void) {
        guard let verifier = codeVerifier else {
            completion(.failure(OAuthError.missingCodeVerifier))
            return
        }
        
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
            "code": code,
            "grant_type": "authorization_code",
            "client_id": Config.clientID,
            "redirect_uri": redirectURI,
            "code_verifier": verifier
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
                let decoder = JSONDecoder()
                let token = try decoder.decode(OAuthToken.self, from: data)
                completion(.success(token))
            } catch {
                print("Token decode error: \(error)")
                if let jsonString = String(data: data, encoding: String.Encoding.utf8) {
                    print("Response: \(jsonString)")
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
