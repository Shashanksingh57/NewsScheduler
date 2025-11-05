# 📱 News Scheduler - iPhone & iPad Installation Guide

Follow these step-by-step instructions to install the News Scheduler app on your iPhone or iPad.

## 📋 **Before You Start**

**What You Need:**
- ✅ Mac computer with macOS
- ✅ iPhone or iPad (iOS 16.0 or later)
- ✅ USB cable (Lightning or USB-C depending on your device)
- ✅ Xcode installed (free from App Store)
- ✅ Apple ID

**Time Required:** 15-30 minutes (first time)

---

## 🚀 **Step 1: Install Xcode (If Not Already Installed)**

1. **Open App Store** on your Mac
2. **Search for "Xcode"**
3. **Click "Get" or "Install"** 
4. **Wait for download** (Xcode is large - about 10GB, can take 30-60 minutes)
5. **Open Xcode** once installed to complete setup

---

## 📁 **Step 2: Open the News Scheduler Project**

1. **Open Finder** and navigate to:
   ```
   /Volumes/Mac External Storage/Real Desktop/AI Projects/applenews_recommender
   ```

2. **Look for the file:** `NewsScheduler.xcodeproj`
   - It might show as "unknown file type" - that's normal!

3. **Open the project** using one of these methods:

   **Method A - Right Click:**
   - Right-click on `NewsScheduler.xcodeproj`
   - Select **"Open With"** → **"Xcode"**

   **Method B - Open Xcode First:**
   - Open Xcode
   - File → Open
   - Navigate to the project folder
   - Select `NewsScheduler.xcodeproj` and click "Open"

4. **Wait for Xcode to load** the project (may take a minute)

---

## 🔐 **Step 3: Set Up Your Apple ID in Xcode**

1. **In Xcode menu bar:** Xcode → Preferences → Accounts
2. **Click the "+" button** in bottom left
3. **Select "Apple ID"** and click "Continue"
4. **Sign in** with your Apple ID and password
5. **Click "Done"** when finished

---

## 📱 **Step 4: Connect and Trust Your Device**

1. **Connect your iPhone or iPad** to your Mac using USB cable
2. **Unlock your device** if it's locked
3. **On your device:** You should see "Trust This Computer?" 
   - Tap **"Trust"**
   - Enter your device passcode if prompted
4. **Your device should now appear** in Xcode's device list

---

## ⚙️ **Step 5: Configure the Project for Your iPhone**

1. **In Xcode, look at the top-left** for the device selector
   - It might say "Any iOS Device" or "iPhone 15 Pro Simulator"

2. **Click the device dropdown** and select **your actual iPhone**
   - Look for your iPhone's name in the list

3. **In the left sidebar,** click on "NewsScheduler" (the blue project icon at the top)

4. **Under "Targets,"** select "NewsScheduler"

5. **In the "Signing & Capabilities" tab:**
   - Make sure **"Automatically manage signing"** is checked
   - Under **"Team,"** select your Apple ID

6. **If you see a red error about Bundle Identifier:**
   - Change the Bundle Identifier to something unique like:
   - `com.yourname.newsscheduler` (replace "yourname" with your actual name)

---

## 🎯 **Step 6: Build and Install the App**

1. **Make sure your iPhone is selected** in the device dropdown (top-left)

2. **Click the Play button** (▶️) in the top-left of Xcode
   - OR press `Cmd + R`

3. **Xcode will build the app** (first time takes 2-3 minutes)
   - You'll see progress in the top status bar

4. **The app will automatically install** on your iPhone and launch!

---

## 🔧 **Step 7: Enable Developer Mode (If Required)**

If you get a "Developer Mode Required" error:

1. **On your iPhone:** Settings → Privacy & Security → Developer Mode
2. **Turn on Developer Mode**
3. **Restart your iPhone** when prompted
4. **After restart:** Go back to Xcode and click the Play button again

---

## ✅ **Success! Your App is Installed**

🎉 **The News Scheduler app should now be on your iPhone's home screen!**

**What you can do now:**
- Open the app and start selecting news topics
- Schedule your reading reminders
- Test notifications (they'll appear as regular iPhone notifications)
- Tap notifications to open Apple News+ with your topics

---

## 🔄 **Important Notes**

**App Duration:**
- With a free Apple ID, the app will work for **7 days**
- After 7 days, just repeat Step 6 (click Play in Xcode) to refresh it

**Keeping the App Longer:**
- Consider getting an Apple Developer account ($99/year) for permanent installation
- Or just refresh weekly using Xcode (it's quick once set up!)

**Troubleshooting:**
- If the app stops working after 7 days, just reconnect your phone and click Play again
- Make sure your iPhone stays unlocked during the first installation

---

## 🆘 **Troubleshooting Common Issues**

### **"No iOS devices available"**
- Make sure iPhone is connected via USB
- Try unplugging and reconnecting
- Make sure iPhone is unlocked and trusted

### **"Signing for NewsScheduler requires a development team"**
- Go to project settings → Signing & Capabilities
- Make sure your Apple ID is selected under "Team"
- Try changing the Bundle Identifier to something unique

### **"Developer Mode Required"**
- iPhone Settings → Privacy & Security → Developer Mode → ON
- Restart iPhone
- Try again in Xcode

### **Build fails with errors**
- Try Product → Clean Build Folder in Xcode
- Wait a minute and try building again
- Make sure you're connected to internet

### **App doesn't appear on iPhone**
- Check if it installed but is in App Library (swipe left from last home screen)
- Try searching for "News" on your iPhone

---

## 📞 **Need Help?**

If you run into issues:
1. **Note exactly which step you're on**
2. **Take a screenshot of any error messages**
3. **Check that all prerequisites are met**
4. **Try the troubleshooting steps above**

Remember: The first installation always takes longer, but once it's set up, refreshing the app only takes 30 seconds!

---

**Enjoy your personalized news reading experience! 📰✨**