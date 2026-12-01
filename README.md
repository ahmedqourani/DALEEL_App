# Dalil (دليل)

Dalil is a mobile app where university students swap things they don't need instead of buying new ones. You post an item, someone else sends you a swap request offering one of their items, you chat, and when the swap is done you rate each other.

The app is in Arabic (RTL). It is a five person university project built with Flutter and Firebase.

## Features

- Sign up and log in with email and password, or with Google. Password reset by email.
- Onboarding and splash screens, with a short guided tour on first use.
- Home screen with search, categories and a "recently added" grid.
- Categories: books, stationery, tools, art supplies, laptops and accessories, sports, other.
- Post a listing: title, description, category, condition, what you want in return, and photos.
- Listing details with a swipeable photo gallery.
- My listings, edit and delete.
- Favorites.
- Swap requests: send one by choosing which of your items you offer. The owner can accept or decline, the sender can cancel.
- Accepting a request opens a chat between the two students. You can also open a chat from a listing.
- When a swap is marked done, both sides can rate each other.
- User profiles with average rating, and edit profile.
- Notifications screen.
- Light and dark theme. The choice is saved on the phone.

## Photos rule (important)

A listing can have at most 3 photos.

- From the gallery you can pick several photos at once, up to the number left.
- A line under the photos shows how many you can still add.
- At 3 photos the picker does not open and a message says the maximum is 3.
- Photos are resized before upload (quality 70, max width 1280) to keep uploads small and light on weak phones.

## Tech stack

- Flutter and Dart (SDK ^3.11.5)
- State management: provider
- Firebase: Authentication (email and Google), Cloud Firestore, Cloud Messaging
- Cloudinary for photo storage (free plan, unsigned upload)
- Other packages: google_sign_in, image_picker, cached_network_image, http, shared_preferences, lottie, flutter_animate, shimmer, showcaseview

Both Firebase and Cloudinary are used on their free plans only (Firebase Spark). Nothing in the app needs a paid plan.

## How the data is stored

- Firestore collections: `users`, `listings`, `swap_requests`, `chats` (with a `messages` subcollection), `reviews`. Notifications and favorites are subcollections under each user.
- A listing document keeps its photo links in an `images` list (up to 3 URLs).
- The photos themselves are on Cloudinary, in the folder `dalil/listings/<listingId>`. Firestore only stores the links.
- Lists are sorted inside the app, so no extra Firestore indexes are needed.

## Folder structure

```
lib/
  main.dart                 starts the app (8 lines)
  bootstrap.dart            starts Firebase, shows the splash, then the app
  app.dart                  MaterialApp, routes, themes, localization
  core/
    constants/              app_routes, app_sizes, app_strings (all Arabic texts)
    theme/                  app_theme (colors), light_theme, dark_theme
    widgets/                shared widgets (buttons, fields, cards, logo, startup splash, ...)
  models/                   app_user, listing, swap_request, chat, review
  providers/                app_providers (all providers in one place), auth, listings,
                            requests, theme, and chat/profile in misc_providers
  services/                 Firebase and Cloudinary code (auth, listing, request, chat,
                            user, notification, cloudinary, session_streams)
  features/
    auth/                   splash, onboarding, login, signup, forgot password
    home/                   shell with bottom bar, home, categories, search
    listings/               add listing, listing details, my listings
    requests/               send request, requests list, request details
    chat/                   chats list, chat room
    favorites/              favorites
    profile/                profile, edit profile, rate user, notifications
```

How the start works: `main.dart` calls `runApp(DalilBootstrap())`. `bootstrap.dart` shows the logo while Firebase starts (and a retry button if it fails). When Firebase is ready it shows `AppProviders`, which creates all the providers and opens `DalilApp`.

Screens talk to providers, providers talk to services, and only services touch Firebase or Cloudinary.

## Setup

You need Flutter installed and an Android phone or emulator.

1. Clone the repo and run `flutter pub get`.
2. Firebase project: the app uses the project `dalil-fc07d`. Download `google-services.json` from the Firebase console (Project settings, your Android app) and put it in `android/app/`. This file is not on GitHub on purpose, so everyone adds it locally. The Android package name is `com.swapit.swap_app`.
3. Google sign-in: add your SHA-1 and SHA-256 keys to the Android app in Firebase (debug key for running, release key for the APK). Then put the Web client ID (the oauth client with client_type 3 in `google-services.json`) in `googleServerClientId` in `lib/core/constants/app_strings.dart`.
4. Firebase console: turn on Authentication (Email/Password and Google) and create the Firestore database. Security rules are set in the console.
5. Cloudinary: make a free account, add an unsigned upload preset named `dalil_unsigned`, and set `cloudName` and `uploadPreset` in `lib/services/cloudinary_service.dart`.

## Run

```
flutter run
```

If you get an error about `google-services.json`, the file is missing or has the wrong name. It must be exactly `google-services.json` inside `android/app/`.

## Build the APK

```
flutter build apk --release --target-platform android-arm,android-arm64,android-x64
```

The APK is at `build/app/outputs/flutter-apk/app-release.apk`. This builds for 32-bit and 64-bit phones, so it installs on most Android devices. On the phone, allow installing from unknown sources.

## Team

Adham Ramadan, Ahmed Qarni, Emad, Nada and Mostafa. The code was uploaded to this repo in parts, one per member.
