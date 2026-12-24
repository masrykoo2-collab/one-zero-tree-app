# iOS update 2026-12-24

Branch `ios-update-2026-12-24` contains the approved app updates: fast startup, corrected four offer banners, compact add button, used-iPhone storage/battery/box and tax filter, Google/Facebook login callback returning to account, one-step back with double-back exit on home, and Firebase notification code.

## Mac build
1. Pull this branch.
2. Run `flutter pub get`, then `cd ios && pod install && cd ..`.
3. Open `ios/Runner.xcworkspace` in Xcode, select the iPhone and the ordinary Apple account team, then build/install.
4. Free-account installs expire after 7 days.

## Firebase iOS
`GoogleService-Info.plist` is not in Git. Add the iOS app in Firebase for bundle ID `com.onezerothree.oneZeroThreeApp`, download `GoogleService-Info.plist`, and add it to `ios/Runner/` in Xcode. Push Notifications capability and APNs require the paid Apple Developer account; without them the app still runs and notification setup reports unavailable.
