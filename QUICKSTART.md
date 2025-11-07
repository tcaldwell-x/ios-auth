# Quick Start Guide - Configure & Run the App

Follow these steps to get your X Timeline app up and running.

## Step 1: Get X API Credentials

1. **Go to X Developer Portal**
   - Visit: https://developer.twitter.com/en/portal/dashboard
   - Sign in with your X account

2. **Create or Select an App**
   - If you don't have an app, create one
   - Click on your app to open its settings

3. **Configure OAuth Settings**
   - Go to **"App settings"** ? **"User authentication settings"**
   - Click **"Set up"** or **"Edit"**
   - Enable **"OAuth 2.0"**
   - Set **"Type of App"** to: **Native App**
   - Set **"Callback URI / Redirect URL"** to: 
     ```
     demo-ios-app://oauth-callback
     ```
   - Under **"App permissions"**, select:
     - ? Read tweets
     - ? Read users  
     - ? Offline access (for refresh tokens)
   - Click **"Save"**

4. **Copy Your Credentials**
   - Find your **Client ID** (under "Keys and tokens")
   - Find your **Client Secret** (under "Keys and tokens")
   - Keep these handy for Step 3

## Step 2: Configure URL Scheme in Xcode

1. **Open the Project**
   - Open `demo-ios-app.xcodeproj` in Xcode

2. **Add URL Scheme**
   - Select the **"demo-ios-app"** target in the project navigator
   - Click the **"Info"** tab at the top
   - Scroll down to **"URL Types"** section
   - Click the **"+"** button to add a new URL Type
   - Fill in:
     - **Identifier**: `com.demo.ios-app.oauth`
     - **URL Schemes**: `demo-ios-app` (just this one scheme, no spaces)
     - **Role**: `Editor`

## Step 3: Add Your Credentials

1. **Open Config.swift**
   - In Xcode, open `demo-ios-app/Config.swift`

2. **Add Your Credentials**
   - Replace the empty strings with your actual credentials:
   ```swift
   static let clientID = "YOUR_CLIENT_ID_HERE"
   static let clientSecret = "YOUR_CLIENT_SECRET_HERE"
   ```
   
   **Example:**
   ```swift
   static let clientID = "aBc123XyZ456..."
   static let clientSecret = "xYz789AbC123..."
   ```

3. **Save the File** (?S)

## Step 4: Verify All Files Are Included

Since your project uses file system synchronization, all Swift files should be automatically included. However, verify these files exist in the project:

- ? `Config.swift`
- ? `OAuth2PKCE.swift`
- ? `AuthManager.swift`
- ? `XAPIClient.swift`
- ? `WebAuthPresentationContextProvider.swift`
- ? `LoginView.swift`
- ? `TimelineView.swift`
- ? `ContentView.swift`
- ? `demo_ios_appApp.swift`

If any are missing, they should appear automatically. If not, you can drag them from Finder into Xcode.

## Step 5: Build and Run

1. **Select a Device/Simulator**
   - Choose an iPhone simulator or connected device from the device menu

2. **Build the Project**
   - Press **?B** (Command + B) or click **Product** ? **Build**

3. **Run the App**
   - Press **?R** (Command + R) or click the **Play** button

4. **Test Authentication**
   - Tap **"Sign in with X"** button
   - A secure browser window should open
   - Sign in with your X account
   - Authorize the app
   - You should be redirected back to the app
   - Your timeline should load!

## Troubleshooting

### "Failed to generate authorization URL"
- ? Check that you've added your Client ID and Secret in `Config.swift`
- ? Make sure there are no extra spaces or quotes

### "Invalid callback URL" or redirect not working
- ? Verify URL scheme is configured in Xcode (Step 2)
- ? Check that callback URI in X Developer Portal matches exactly: `demo-ios-app://oauth-callback`
- ? Make sure there are no typos

### Build Errors
- ? Make sure all Swift files are in the project (check project navigator)
- ? Try cleaning the build folder: **Product** ? **Clean Build Folder** (??K)

### Authentication Opens Browser But Doesn't Redirect
- ? Check that the URL scheme `demo-ios-app` is configured correctly
- ? Verify the callback URI in X Developer Portal matches: `demo-ios-app://oauth-callback`

### "Failed to load timeline"
- ? Make sure your app has the necessary API access level
- ? Check that you granted the required permissions (Read tweets, Read users)
- ? Verify your access token is valid

## What Happens Next?

Once authenticated:
- ? Your access token is saved securely
- ? You can view your timeline
- ? Pull down to refresh your timeline
- ? Tokens persist across app restarts
- ? Automatic token refresh when needed

## Next Steps

- Customize the UI in `LoginView.swift` and `TimelineView.swift`
- Add more features using the X API v2 endpoints
- Consider storing tokens in Keychain for better security (production apps)

---

**Need Help?**
- Check `SETUP.md` for more detailed information
- Review X API documentation: https://developer.twitter.com/en/docs
