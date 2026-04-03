# Dastern Mini - Google Play Deployment Guide

## Configuration Summary
- **Application ID**: `com.rayu.dasternmini`
- **App Name**: Dastern Mini
- **Target SDK**: 35
- **Min SDK**: 21

## Step 1: Generate Upload Keystore

Run this command (Linux/Mac):
```bash
keytool -genkey -v \
  -keystore android/app/upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias upload
```

**IMPORTANT**: Save your keystore password securely! You cannot recover it.

## Step 2: Create key.properties

Create `android/key.properties` with:
```properties
storePassword=YOUR_KEYSTORE_PASSWORD
keyPassword=YOUR_KEYSTORE_PASSWORD
keyAlias=upload
storeFile=upload-keystore.jks
```

Replace `YOUR_KEYSTORE_PASSWORD` with your actual password.

## Step 3: Build Release AAB

```bash
# Clean and build
flutter clean
flutter pub get
flutter build appbundle --release

# With obfuscation (recommended)
flutter build appbundle --release \
  --obfuscate \
  --split-debug-info=build/app/outputs/symbols
```

Output: `build/app/outputs/bundle/release/app-release.aab`

## Step 4: Google Play Console Setup

1. Go to https://play.google.com/console
2. Create new app "Dastern Mini"
3. Complete Store Listing with:
   - Short description (80 chars max)
   - Full description (4000 chars max)
   - App icon (512x512 PNG, no transparency)
   - Feature graphic (1024x500)
   - Screenshots (min 2)
4. Complete App Content declarations
5. Add Privacy Policy URL

## Step 5: Testing (New Developer Requirement)

If your account was created after Nov 13, 2023:
1. Create Closed Testing release
2. Add 12+ testers
3. Wait 14 consecutive days
4. Apply for Production access

## Step 6: Publish

1. Go to Production > Create new release
2. Upload `app-release.aab`
3. Add release notes
4. Submit for review

## Auto-Update

Google Play handles auto-updates automatically. Users with auto-update enabled will receive updates when you publish new versions with incremented versionCode.

## Publishing Updates

1. Increment version in `pubspec.yaml`: `version: 1.0.1+2`
2. Build new AAB
3. Upload to Production
4. Submit for review

## Security Reminders

- NEVER commit `key.properties` or `upload-keystore.jks` to git
- Back up keystore in multiple secure locations
- Losing keystore = new app package required
