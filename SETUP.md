# iOS X Timeline Demo - Setup Instructions

This app implements OAuth2.0 PKCE flow for X (Twitter) authentication and displays the user's timeline.

## Prerequisites

1. An X Developer Account with API access
2. An X App created in the [X Developer Portal](https://developer.twitter.com/)

## Setup Steps

### 1. Create an X App

1. Go to [X Developer Portal](https://developer.twitter.com/)
2. Navigate to your project/app
3. Note your **Client ID** and **Client Secret**
4. Under "App settings" ? "User authentication settings":
   - Enable "OAuth 2.0"
   - Set **Callback URI / Redirect URL** to: `demo-ios-app://oauth-callback`
   - Set **App permissions** to include: `Read tweets`, `Read users`, and `Offline access` (for refresh tokens)
   - Set **Type of App** to: Native App

### 2. Configure URL Scheme in Xcode

1. Open your project in Xcode
2. Select your app target
3. Go to the **Info** tab
4. Expand **URL Types**
5. Click the **+** button to add a new URL Type
6. Set:
   - **Identifier**: `com.demo.ios-app.oauth`
   - **URL Schemes**: `demo-ios-app`
   - **Role**: Editor

### 3. Set Client Credentials

1. Open `Config.swift`
2. Find the properties:
   ```swift
   static let clientID = ""
   static let clientSecret = ""
   ```
3. Replace the empty strings with your actual Client ID and Client Secret from step 1

**?? Security Note**: In a production app, you should:
- Store credentials securely (e.g., in Keychain)
- Use environment variables or a secure configuration file
- Never commit credentials to version control

### 4. Build and Run

1. Build the project in Xcode (?B)
2. Run on a simulator or device (?R)
3. Tap "Sign in with X" to begin authentication
4. After authorization, you'll be redirected back to the app and see your timeline

## Features

- ? OAuth2.0 PKCE flow implementation using `ASWebAuthenticationSession` (iOS best practice)
- ? Secure token storage using UserDefaults
- ? Automatic token refresh
- ? User timeline display
- ? Pull-to-refresh timeline
- ? Error handling and loading states
- ? Proper deep linking support for OAuth callbacks

## Troubleshooting

### "Failed to generate authorization URL"
- Ensure `clientID` is set in `OAuth2PKCE.swift`

### "Invalid callback URL" or redirect not working
- Verify the URL scheme is configured correctly in Xcode (step 2)
- Verify the callback URI matches exactly in X Developer Portal: `demo-ios-app://oauth-callback`

### "Authentication failed"
- Check that Client ID and Secret are correct
- Verify OAuth 2.0 is enabled in X Developer Portal
- Check that the required scopes are granted

### "Failed to load timeline"
- Ensure your app has the necessary API access level
- Verify the access token is valid
- Check X API status and rate limits

## API Endpoints Used

- Authorization: `https://twitter.com/i/oauth2/authorize`
- Token Exchange: `https://api.twitter.com/2/oauth2/token`
- User Timeline: `https://api.twitter.com/2/tweets/search/recent`
- Current User: `https://api.twitter.com/2/users/me`

## Notes

- The app uses X API v2 for fetching timeline data
- OAuth flow uses `ASWebAuthenticationSession` for secure, native iOS authentication
- Refresh tokens are stored for automatic re-authentication
- Tokens persist across app launches using UserDefaults
- Follows iOS best practices for OAuth 2.0 PKCE implementation
