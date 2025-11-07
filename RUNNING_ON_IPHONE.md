# Running the App on Your iPhone

Follow these steps to run the app on your physical iPhone device.

## Prerequisites

1. **Mac** with Xcode installed
2. **iPhone** connected via USB cable (or wireless connection)
3. **Apple ID** (free developer account works)
4. **iPhone** running iOS 14.0 or later (recommended: latest iOS)

## Step 1: Connect Your iPhone

1. **Connect your iPhone** to your Mac using a USB cable
2. **Unlock your iPhone** (enter passcode if prompted)
3. On your iPhone, you may see: **"Trust This Computer?"**
   - Tap **"Trust"**
   - Enter your iPhone passcode if prompted

## Step 2: Configure Signing in Xcode

1. **Open** `demo-ios-app.xcodeproj` in Xcode

2. **Select your project** in the navigator (top item, "demo-ios-app")

3. **Select the target** "demo-ios-app" in the main editor

4. Click the **"Signing & Capabilities"** tab

5. **Check "Automatically manage signing"**

6. **Select your Team**:
   - Click the **"Team"** dropdown
   - Sign in with your **Apple ID** if needed:
     - Xcode ? Settings (or Preferences) ? Accounts
     - Click the **"+"** button
     - Select **"Apple ID"**
     - Enter your Apple ID credentials
     - Close Settings
   - Back in Signing & Capabilities, select your team from the dropdown

7. Xcode will automatically:
   - Generate a signing certificate
   - Create a provisioning profile
   - Set the Bundle Identifier

## Step 3: Select Your iPhone

1. At the top of Xcode, click the **device dropdown** (next to the play button)
2. You should see your iPhone listed (e.g., "Taylor's iPhone")
3. **Select your iPhone**

## Step 4: Build and Run

1. Click the **Play button** (??) or press **?R**

2. Xcode will:
   - Build the app
   - Install it on your iPhone
   - Launch it automatically

3. **First time only**: On your iPhone, you'll see:
   - **"Untrusted Developer"** message
   - Go to: **Settings** ? **General** ? **VPN & Device Management** (or **Device Management**)
   - Tap on your developer account
   - Tap **"Trust [Your Name]"**
   - Tap **"Trust"** in the confirmation dialog

4. The app should now launch on your iPhone!

## Step 5: Configure URL Scheme (Important!)

For OAuth to work on a physical device, you need to ensure the URL scheme is configured:

1. In Xcode, select your **target** ? **Info** tab
2. Scroll to **URL Types**
3. Make sure you have:
   - **Identifier**: `com.demo.ios-app.oauth`
   - **URL Schemes**: `demo-ios-app`
   - **Role**: `Editor`

## Step 6: Test the App

1. Open the app on your iPhone
2. Make sure you've:
   - ? Added Client ID and Secret to `Config.swift`
   - ? Configured the callback URI in X Developer Portal: `demo-ios-app://oauth-callback`
3. Tap **"Sign in with X"**
4. Complete the OAuth flow
5. View your timeline!

## Troubleshooting

### "No signing certificate found"
- Make sure you've added your Apple ID in Xcode Settings ? Accounts
- Check that "Automatically manage signing" is enabled
- Try selecting a different team, or create a new one

### "Device not found"
- Make sure your iPhone is unlocked
- Check that you've trusted the computer
- Try unplugging and reconnecting the USB cable
- Make sure you're using a data cable (not just charging cable)

### "Failed to register bundle identifier"
- The bundle ID might be taken
- In Signing & Capabilities, try changing the Bundle Identifier to something unique:
  - Example: `com.yourname.demo-ios-app`
  - Click "Edit" next to the Bundle Identifier

### "App installation failed"
- Check your iPhone has enough storage
- Make sure your iPhone is unlocked
- Try restarting Xcode
- Clean build folder: **Product** ? **Clean Build Folder** (??K)

### "Untrusted Developer" persists
- Settings ? General ? VPN & Device Management
- Find your developer account
- Tap it and select "Trust"
- If it doesn't appear, rebuild and install the app again

### OAuth redirect doesn't work
- Verify the URL scheme is configured correctly
- Make sure the callback URI in X Developer Portal matches exactly: `demo-ios-app://oauth-callback`
- Try uninstalling and reinstalling the app

### App crashes on launch
- Check Xcode console for errors
- Make sure `Config.swift` has valid credentials
- Verify all required permissions are set

## Wireless Debugging (Optional)

If you want to debug without a cable:

1. **First time**: Connect via USB
2. In Xcode, go to **Window** ? **Devices and Simulators**
3. Select your iPhone
4. Check **"Connect via network"**
5. Wait for it to connect wirelessly
6. You can now disconnect the USB cable!

**Note**: Your iPhone and Mac must be on the same Wi-Fi network.

## Testing Checklist

Before testing on your iPhone:
- [ ] Client ID and Secret added to `Config.swift`
- [ ] URL scheme configured in Xcode
- [ ] Callback URI set in X Developer Portal: `demo-ios-app://oauth-callback`
- [ ] App builds successfully (?B)
- [ ] iPhone is trusted and connected
- [ ] Signing is configured correctly

## Differences from Simulator

- **Real network**: Uses your actual internet connection
- **Real OAuth flow**: Will open Safari/Chrome for authentication
- **Better performance**: Real device performance
- **Camera/Photos**: Can access real device features if needed
- **Push notifications**: Can test push notifications (if implemented)

---

**Need Help?**
- Check Xcode console for detailed error messages
- Make sure your iPhone is running a compatible iOS version
- Verify all setup steps are complete
