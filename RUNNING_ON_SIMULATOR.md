# Running the App on iOS Simulator

Follow these steps to run the app on an iOS Simulator:

## Step 1: Open the Project in Xcode

1. Open **Xcode** (if not already open)
2. Navigate to **File** ? **Open** (or press ?O)
3. Select the `demo-ios-app.xcodeproj` file
4. Click **Open**

## Step 2: Select an iOS Simulator

1. At the top of the Xcode window, look for the **scheme selector** (device/simulator dropdown)
2. Click the dropdown next to the play/stop buttons
3. You'll see options like:
   - **iPhone 15 Pro** (or any iPhone model)
   - **iPad Pro** (if you want iPad)
   - **My Mac** (for macOS)
   - **Any iOS Device** (for physical device)

4. Select an **iPhone simulator** (e.g., "iPhone 15 Pro" or "iPhone 15")

## Step 3: Start the Simulator

If the simulator isn't running yet:
1. Xcode will automatically launch the simulator when you run the app
2. Or you can manually start it: **Xcode** ? **Open Developer Tool** ? **Simulator**

## Step 4: Build and Run

1. Click the **Play button** (??) in the top-left toolbar
   - Or press **?R** (Command + R)
   - Or go to **Product** ? **Run**

2. Wait for the build to complete:
   - Xcode will compile all your Swift files
   - The simulator will launch (if not already running)
   - The app will install and launch automatically

## Step 5: Test the App

Once the app launches in the simulator:

1. You should see the **LoginView** with a "Sign in with X" button
2. **Before testing authentication**, make sure you've:
   - ? Added your Client ID and Secret to `Config.swift`
   - ? Configured the URL scheme in Xcode (Info tab ? URL Types)
   - ? Set up the callback URI in X Developer Portal

3. Click **"Sign in with X"** to test the OAuth flow
4. After authentication, you'll see your timeline

## Troubleshooting

### "No such module" errors
- Make sure all Swift files are included in the target
- Try **Product** ? **Clean Build Folder** (??K)

### Simulator won't start
- Check that you have Xcode Command Line Tools installed
- Try restarting Xcode

### App crashes on launch
- Check the Xcode console for error messages
- Make sure `Config.swift` has your credentials set

### Build fails
- Check that you've set your Client ID and Secret in `Config.swift`
- Verify all files are saved (?S)

## Quick Commands Reference

- **?R** - Build and Run
- **?B** - Build only
- **?.** - Stop running app
- **??K** - Clean Build Folder
- **?K** - Clear console

## Simulator Tips

- **Rotate device**: **??** or **??**
- **Home button**: **??H**
- **Shake gesture**: **??Z**
- **Take screenshot**: **?S** (when simulator is selected)
- **Reset simulator**: **Device** ? **Erase All Content and Settings**

---

**Note**: If you're building for a physical device, you'll need to:
1. Sign in with your Apple ID in Xcode settings
2. Select your connected device from the device dropdown
3. Trust the developer certificate on your device
