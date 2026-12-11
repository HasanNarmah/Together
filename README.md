# Together

Together is a native iOS and iPadOS app that helps internally and externally displaced people stay connected, share updates with their community and plan safer movement. It started as my final-year dissertation project (*Refugee support network mobile application*, Brunel University, 2023), and this repo is a full rebuild in modern SwiftUI.

## Features
- **Accounts:** Individual or Organisation sign-up, sign-in, session restore and password reset
- **Community feed:** text and photo posts, reactions, and deleting your own posts. Photos are downscaled and their location data is removed before upload.
- **Nearby map:** shelters, medical, relief and government locations, plus unsafe zones. It suggests safe places, gives directions, lets users report unsafe areas and warns you when you enter one.
- **Messaging:** real-time one-to-one chats and new message requests
- **Search and profiles:** find users, view profiles and edit your own
- **Privacy (GDPR):** location opt-out, control over whether you appear in search, data export and full account deletion

## Tech stack
Swift 6 with strict concurrency, SwiftUI, Observation, MapKit, Core Location, Keychain and Swift Testing. It has no third-party dependencies.

## Architecture
The app uses MVVM with a protocol-based service layer and one composition root (`AppDependencies`). It currently runs on an in-app mock backend, built as an actor that behaves like a document database. To connect a real backend such as Firebase, you implement the service protocols and change one file. No view code needs to change.

## Getting started
1. Open `Together.xcodeproj` in Xcode 16 or later. The deployment target is iOS 18.
2. Set your signing team and bundle ID.
3. Run the app and sign in with `demo@together.app` / `Together123`.
4. Press ⌘U to run the tests.

> All map locations are sample data. They are not real safety information.