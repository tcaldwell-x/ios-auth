# iOS Deep Link Flow with X App

The app now supports the enhanced iOS OAuth flow that uses the X app for a better user experience when the X app is installed on the device.

## How It Works

1. **Checks if X app is installed** - Uses `UIApplication.shared.canOpenURL()` to detect the `twitter://` scheme
2. **If X app is installed**:
   - Uses `https://x.com/i/oauth2_start_flow` endpoint
   - Opens the X app directly using `UIApplication.shared.open()`
   - User authenticates in the native X app
   - X app redirects back to your app via the callback URL
3. **If X app is NOT installed**:
   - Falls back to standard web flow using `ASWebAuthenticationSession`
   - Uses `https://twitter.com/i/oauth2/authorize` endpoint
   - Opens in a secure browser session

## Configuration

### Info.plist Setup

The app is already configured with:
- ? `LSApplicationQueriesSchemes` with `twitter` (allows querying for X app)
- ? `CFBundleURLTypes` with `demo-ios-app` scheme (for callbacks)

### Code Implementation

The implementation automatically:
- Detects X app presence
- Chooses the appropriate flow
- Handles fallback gracefully

## Testing

### On Physical Device (X App Installed)
1. Install the X app from the App Store
2. Run your app
3. Tap "Sign in with X"
4. Should open the X app for authentication

### On Simulator (X App Not Installed)
1. Run your app on simulator
2. Tap "Sign in with X"
3. Should fall back to web flow automatically
4. Opens in secure browser session

### Testing Both Flows
- **With X app**: Uninstall X app ? test ? should use web flow
- **Without X app**: Install X app ? test ? should use deep link flow

## Benefits

? **Better UX**: Native app experience when X app is installed  
? **Automatic fallback**: Gracefully handles when X app is not available  
? **Seamless**: No extra steps for users  
? **Secure**: Still uses PKCE regardless of flow chosen

## Technical Details

### Deep Link Flow Endpoint
- URL: `https://x.com/i/oauth2_start_flow`
- Parameters: Same as standard OAuth 2.0 flow
- Method: `UIApplication.shared.open()`

### Web Flow Endpoint
- URL: `https://twitter.com/i/oauth2/authorize`
- Method: `ASWebAuthenticationSession`

Both flows use the same:
- PKCE implementation
- Token exchange endpoint
- Callback handling
- State validation

## Troubleshooting

### Deep link doesn't work
- Verify X app is installed
- Check `LSApplicationQueriesSchemes` in Info.plist includes `twitter`
- Ensure callback URL is properly configured

### Always uses web flow
- Check if X app is actually installed
- Verify the `twitter://` scheme can be opened
- Check console logs for errors

### Callback not received
- Verify URL scheme is configured: `demo-ios-app://oauth-callback`
- Check X Developer Portal callback URI matches exactly
- Ensure `onOpenURL` handler is set up in App file

---

**Note**: The deep link flow requires the X app to be installed. The app automatically falls back to the web flow if the X app is not available, so it works on both simulators and devices regardless of X app installation.
