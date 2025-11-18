//
//  LoginView.swift
//  demo-ios-app
//
//  Login view for X authentication
//

import SwiftUI

struct LoginView: View {
    @ObservedObject var authManager = AuthManager.shared
    @State private var showDebugInfo = false
    @State private var showURLCopiedAlert = false
    
    var body: some View {
        VStack(spacing: 30) {
            Text("Welcome to Demo App")
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundColor(.white)
            
            Text("Sign in to view your timeline")
                .font(.subheadline)
                .foregroundColor(.gray)
            
            if let errorMessage = authManager.errorMessage {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Error:")
                        .font(.headline)
                        .foregroundColor(.red)
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundColor(.red)
                }
                .padding()
                .background(Color.red.opacity(0.2))
                .cornerRadius(8)
            }
            
            VStack(spacing: 12) {
                Button(action: {
                    authManager.startLogin()
                }) {
                    HStack {
                        Image(systemName: "person.badge.key.fill")
                        Text("Sign in with X")
                    }
                    .font(.headline)
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white)
                    .cornerRadius(10)
                }
                .disabled(authManager.isLoading)
                
                // Test Web Flow Button (for debugging)
                Button(action: {
                    authManager.startLogin(forceWebFlow: true)
                }) {
                    HStack {
                        Image(systemName: "safari")
                        Text("Test Web Flow (Debug)")
                    }
                    .font(.caption)
                    .foregroundColor(.gray)
                    .frame(maxWidth: .infinity)
                    .padding(8)
                    .background(Color.gray.opacity(0.2))
                    .cornerRadius(8)
                }
                .disabled(authManager.isLoading)
                
                // Test Deep Link URL in Safari (for debugging middleware)
                if let deepLinkURL = authManager.lastOpenedURL, let url = URL(string: deepLinkURL) {
                    Button(action: {
                        UIApplication.shared.open(url)
                    }) {
                        HStack {
                            Image(systemName: "link")
                            Text("Test Deep Link URL in Safari")
                        }
                        .font(.caption)
                        .foregroundColor(.orange)
                        .frame(maxWidth: .infinity)
                        .padding(8)
                        .background(Color.orange.opacity(0.2))
                        .cornerRadius(8)
                    }
                }
            }
            
            if authManager.isLoading {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .padding()
            }
            
            // Debug Info Section
            Button(action: {
                showDebugInfo.toggle()
            }) {
                HStack {
                    Image(systemName: showDebugInfo ? "chevron.down" : "chevron.right")
                    Text("Debug Info")
                        .font(.caption)
                }
                .foregroundColor(.gray)
            }
            
            if showDebugInfo {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        DebugInfoRow(label: "Client ID", value: Config.clientID.isEmpty ? "❌ Not set" : "✅ \(String(Config.clientID.prefix(20)))...")
                        DebugInfoRow(label: "Client Secret", value: Config.clientSecret.isEmpty ? "❌ Not set" : "✅ Set")
                        DebugInfoRow(label: "Redirect URI", value: Config.redirectURI)
                        DebugInfoRow(label: "Configured", value: Config.isConfigured ? "✅ Yes" : "❌ No")
                        
                        Divider()
                            .background(Color.gray)
                        
                        // Troubleshooting Section
                        VStack(alignment: .leading, spacing: 8) {
                            Text("⚠️ If X app shows 'Something went wrong':")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.orange)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("1. Verify redirect_uri in X Developer Portal:")
                                    .font(.system(size: 11))
                                    .foregroundColor(.gray)
                                Text("   Must be exactly: demo-ios-app://oauth-callback")
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundColor(.white)
                                    .padding(.leading, 8)
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("2. Check App Type in X Developer Portal:")
                                    .font(.system(size: 11))
                                    .foregroundColor(.gray)
                                Text("   Must be: Native App (not Web App)")
                                    .font(.system(size: 10))
                                    .foregroundColor(.white)
                                    .padding(.leading, 8)
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("3. Verify Client ID matches:")
                                    .font(.system(size: 11))
                                    .foregroundColor(.gray)
                                Text("   X Portal: \(String(Config.clientID.prefix(20)))...")
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundColor(.white)
                                    .padding(.leading, 8)
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("4. Check Server Middleware Logs:")
                                    .font(.system(size: 11))
                                    .fontWeight(.bold)
                                    .foregroundColor(.orange)
                                Text("   • Is oauth2MobileRedirect middleware being called?")
                                    .font(.system(size: 10))
                                    .foregroundColor(.white)
                                    .padding(.leading, 8)
                                Text("   • What does req.query.client_id contain?")
                                    .font(.system(size: 10))
                                    .foregroundColor(.white)
                                    .padding(.leading, 8)
                                Text("   • What does decider.isAvailable('allow_all_oauth2_mobile_redirect') return?")
                                    .font(.system(size: 10))
                                    .foregroundColor(.white)
                                    .padding(.leading, 8)
                                Text("   • Is client_id in ALLOWED_APP_IDS array?")
                                    .font(.system(size: 10))
                                    .foregroundColor(.white)
                                    .padding(.leading, 8)
                            }
                            .padding(.top, 4)
                        }
                        .padding(8)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(6)
                        
                        Divider()
                            .background(Color.gray)
                        
                        // Deep Link URL Section
                        if let deepLinkURL = authManager.lastOpenedURL {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text("Deep Link URL:")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                    Spacer()
                                    Button(action: {
                                        UIPasteboard.general.string = deepLinkURL
                                        showURLCopiedAlert = true
                                    }) {
                                        Image(systemName: "doc.on.doc")
                                            .font(.caption)
                                            .foregroundColor(.blue)
                                    }
                                }
                                Text(deepLinkURL)
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundColor(.white)
                                    .padding(8)
                                    .background(Color.gray.opacity(0.3))
                                    .cornerRadius(4)
                                    .lineLimit(nil)
                            }
                        }
                        
                        // Callback URL Section
                        if let callbackURL = authManager.lastCallbackURL {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text("Last Callback URL:")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                    Spacer()
                                    Button(action: {
                                        UIPasteboard.general.string = callbackURL
                                        showURLCopiedAlert = true
                                    }) {
                                        Image(systemName: "doc.on.doc")
                                            .font(.caption)
                                            .foregroundColor(.blue)
                                    }
                                }
                                Text(callbackURL)
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundColor(.white)
                                    .padding(8)
                                    .background(Color.gray.opacity(0.3))
                                    .cornerRadius(4)
                                    .lineLimit(nil)
                            }
                        }
                    }
                    .padding()
                    .background(Color.gray.opacity(0.2))
                    .cornerRadius(8)
                }
            }
            
            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
        .alert("URL Copied", isPresented: $showURLCopiedAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("The URL has been copied to your clipboard.")
        }
    }
}

struct DebugInfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label + ":")
                .font(.caption)
                .foregroundColor(.gray)
            Spacer()
            Text(value)
                .font(.caption)
                .foregroundColor(.white)
        }
    }
}

#Preview {
    LoginView()
}
