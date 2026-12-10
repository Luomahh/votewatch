# VoteWatch

A citizen reporting app for election day in Nigeria, built with Flutter and Firebase.
People can report incidents such as ballot rigging, violence, vote buying and late materials,
and share polling unit results from the result sheet.

## Features
- Sign in with email and password, or continue as a guest (guests get an automatic name and can
  upgrade to a full account later without losing their reports)
- Report an incident with a category, description, up to 3 photos and GPS coordinates
- Browse all reports in a live feed and filter by category
- "I also saw this" confirmations on other people's reports
- State, LGA and ward pickers using INEC's electoral geography (37 states, 774 LGAs, 8,809 wards)
- Submit polling unit results with a score for each INEC-registered party, turnout checks
  and a photo of the result sheet
- Running tally across all submitted units, plus a unit-by-unit list with search
- In-app alerts for new reports, and an emergency call button

## Important
All reports and results are citizen-submitted and unverified. They are not official
results and the app says so on every screen.

## Tech
Flutter, Firebase Authentication, Cloud Firestore, Firebase Cloud Messaging,
image_picker, geolocator.

## Running it
1. Create a Firebase project and enable Email/Password and Anonymous sign-in.
2. Create a Firestore database and publish `firestore.rules`.
3. Register an Android app in the Firebase console, download `google-services.json`
   and put it in `android/app/` (it is not included in this repo).
4. `flutter pub get` then `flutter run`.

## Data sources
- Party list: INEC announcements and its final candidates list for the January 2027 elections.
- States, LGAs and wards: INEC's voter registration portal, via the open-source
  `nigeria-inec-geo` dataset.
