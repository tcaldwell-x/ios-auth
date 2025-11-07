//
//  WebAuthPresentationContextProvider.swift
//  demo-ios-app
//
//  Presentation context provider for ASWebAuthenticationSession
//

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif
import AuthenticationServices

class WebAuthPresentationContextProvider: NSObject, ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        #if os(iOS) || os(visionOS)
        // Find the first active window scene (iOS/visionOS)
        if let windowScene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
           let window = windowScene.windows.first(where: { $0.isKeyWindow }) {
            return window
        }
        
        // Fallback: return any window from any active scene
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first {
            return window
        }
        
        // Last resort: create a new window (shouldn't happen in normal circumstances)
        return UIWindow()
        #elseif os(macOS)
        // macOS: Use NSWindow from the key window
        if let keyWindow = NSApplication.shared.keyWindow {
            return keyWindow
        }
        // Fallback: get any window
        if let window = NSApplication.shared.windows.first {
            return window
        }
        // Last resort: create a new window
        return NSWindow()
        #else
        // Fallback for other platforms
        fatalError("Unsupported platform")
        #endif
    }
}
