//
//  LoginView.swift
//  demo-ios-app
//
//  Login view for X authentication
//

import SwiftUI

struct LoginView: View {
    @ObservedObject var authManager = AuthManager.shared
    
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
                Text(errorMessage)
                    .foregroundColor(.red)
                    .padding()
                    .background(Color.red.opacity(0.2))
                    .cornerRadius(8)
            }
            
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
            
            if authManager.isLoading {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .padding()
            }
            
            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}

#Preview {
    LoginView()
}
