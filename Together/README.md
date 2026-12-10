# Together

A SwiftUI iOS app that helps internally and externally displaced people stay connected, share community updates and plan safer movement. It is built from the final-year dissertation *Refugee support network mobile application* (Brunel, 2023), using the chosen high-fidelity design (Iteration 3) and the implementation renders.

## Requirements

- Xcode 16 or later (Xcode 26+ recommended; native controls pick up the current system design automatically)
- iOS 18.0 deployment target, iPhone and iPad
- Swift 6 language mode with strict concurrency
- No third-party dependencies

## Running

1. Open `Together.xcodeproj`.
2. Select the **Together** target › Signing & Capabilities and choose your team. Change the bundle identifier from `com.example.together` if needed.
3. Run on a simulator or device. Sign in with the demo account (Debug builds show a **Use demo account** button):
   - Email: `demo@together.app`
   - Password: `Together123`
4. Run the tests with ⌘U (Swift Testing).

To try Nearby in the simulator, use Features › Location › Custom Location (for example 49.84, 24.03 for Lviv).

Mock data persists between launches in Application Support. Delete the app to reset it.

If the project file ever fails to open, regenerate it with XcodeGen: `brew install xcodegen && xcodegen` (uses `project.yml`).

## Architecture

MVVM with a protocol-based data layer and a single composition root.

```
Together/
  App/            Entry point, AppDependencies (DI), SessionStore, root + tab navigation
  Core/
    Models/       User, Post, Place, Conversation, Message, AppError
    Services/     AuthService, UserRepository, PostRepository, NearbyRepository, MessagingService
    Mock/         MockBackend (actor) + mock implementations of every service, SampleData
    Location/     LocationProviding (CLLocationUpdate / CLServiceSession), SafeLocationAdvisor
    Media/        MediaStorage, ImageLoading, ImageProcessor (downscale + strip EXIF/GPS)
    Security/     SessionTokenStore (Keychain)
    Validation/   CredentialValidator
  DesignSystem/   BrandMark, buttons, form fields, RemoteImage/AvatarView, load states
  Features/       Auth, Feed, Nearby, Search, Profile, Messages (View + ViewModel per screen)
TogetherTests/    Swift Testing suites for services, view models and the safe-place logic
```

- View models are `@MainActor @Observable` classes; views own them with `@State`.
- Services are `Sendable` protocols injected through `@Environment(\.dependencies)`.
- Real-time features (messages, map updates) use `AsyncThrowingStream`, which maps directly onto Firestore snapshot listeners or WebSockets.
- `MockBackend` is an actor that behaves like a document database: atomic writes, denormalised author data on posts, cascading account deletion and change notifications.

## Connecting a real backend later

Every feature talks only to the protocols in `Core/Services` and `Core/Media`. To go live:

1. Implement each protocol against your backend (for example `FirebaseAuthService: AuthService`, `FirestorePostRepository: PostRepository`, `FirebaseStorageMedia: MediaStorage`).
2. Replace the mock construction in `AppDependencies.live()` with your implementations. No view or view model changes are needed.
3. Use `URLSessionImageLoader` (or a CDN-backed loader) as `imageLoader`.
4. Keep `KeychainTokenStore` for any session token your backend issues.

The mock services' unit tests document the behaviour a real implementation should match (duplicate email/username rejection, author-only deletion, privacy-aware search, conversation de-duplication and so on).

## Feature coverage

| Dissertation requirement | Status | Where |
|---|---|---|
| FR1 Register for one of two account types | Done: Individual or Organisation, optional profile photo | `Features/Auth/RegisterView` |
| FR2 Log in after registration | Done, plus session restore and password reset | `SignInView`, `PasswordResetView`, `SessionStore` |
| FR3–FR5 Post text only, photo only, or both | Done, with on-device downscaling and metadata stripping | `Features/Feed/CreatePostView` |
| FR6 Interact with posts | Done: thumbs up / thumbs down with toggle | `PostRow` |
| FR7 Delete posts | Done: own posts only, with confirmation | `PostRow`, `MockPostRepository` |
| FR8 Search for users | Done: debounced, respects "show me in search" | `Features/Search` |
| FR9 View map | Done: unsafe zones, shelters, relief, medical and government locations; filters; directions; safe-place suggestions; community unsafe-area reports; in-zone warning | `Features/Nearby` |
| FR10 View profile | Done: own and other users' profiles via one shared view | `ProfileContentView` |
| FR11 Close account | Done: deletes account, posts, photos, reactions and conversations | `PrivacySettingsView`, `MockAuthService.deleteAccount` |
| FR12 Message other users | Done (was not implemented in the original build) | `Features/Messages/ChatView` |
| FR13 Create new chats | Done: New Message picker and Message button on profiles | `NewMessageView`, `UserProfileView` |
| NFR1 No duplicate registrations | Done: email and username (case-insensitive) | `MockAuthService` |
| NFR2 GDPR choices | Done: location opt-out, search visibility, message requests, data export, deletion | `PrivacySettingsView` |
| NFR3/NFR5 No artificial limits on posts or users | Done | |
| NFR6/NFR7 Smooth with many users/posts | Paginated feed, lazy lists, image caching and downscaling | `FeedViewModel`, `RemoteImage` |
| NFR8 Maintainable, easy to extend | MVVM + DI + protocols; tests | |
| NFR9 Any end-user OS | iPhone and iPad. Android/web need a separate client (listed as future work in the dissertation) | |
| Profile editing ("account updates" failed in Fig. 51) | Done: username, bio, photo | `EditProfileView` |

### Future work from Chapter 8 (not built yet)

Live conflict-data API feed for Nearby (the `NearbyRepository.placeUpdates()` stream is ready for it), relief organisation and government partnerships (verified data would use `PlaceSource.verifiedPartner`), resource trading/sharing, turn-by-turn group navigation (directions currently hand off to Apple Maps), push-notification attack warnings, proximity user finder, and cross-platform clients.

### Notes

- All map locations are sample data and are labelled as such in the app. They are not real safety information.
- The mock messaging service sends an automatic reply after two seconds so the live chat can be tried on one device. Turn this off with `simulatesReplies: false` in `AppDependencies.live()`.
