# App Store checklist (avoid rejection)

Goal: first submission approved. Tick each line before submitting.

## Phase A: app settings ✅ (done 2026-11-27)
- [x] Google sign-in hidden on iPhone until `GOOGLE_IOS_CLIENT_ID` is set (2.1: no broken buttons)
- [x] Privacy manifest `ios/Runner/PrivacyInfo.xcprivacy` (no tracking; UserDefaults CA92.1)
- [x] iPhone only (`TARGETED_DEVICE_FAMILY = 1`): no iPad screenshots or iPad review
- [x] Portrait only on iPhone
- [x] `ITSAppUsesNonExemptEncryption = false` (only standard HTTPS)
- [x] Delete account in the app (5.1.1(v)) — Profile → Delete account
- [x] No link to Google Play on iPhone (Rate on Google Play hidden)
- [x] No forced sign-up: guests can learn (5.1.1)
- [x] No ads, no tracking: no ATT prompt needed

## Phase B: needs the owner
- [ ] Google Cloud iOS client → `GOOGLE_IOS_CLIENT_ID` in env.json + reversed client id as URL scheme in Info.plist
- [ ] Privacy policy (name / contact email / data region) hosted at halloleute.app
- [ ] Support page URL (halloleute.app)

## Phase C: Apple Developer account active
- [ ] Sign in with Apple (4.8), shown next to Google everywhere Google appears
- [ ] TestFlight on a real iPhone: every screen and button, email + Google + Apple sign-in, sign out, delete account, notifications permission, offline start
- [ ] App Store Connect: App Privacy answers match PrivacyInfo.xcprivacy and the privacy policy
- [ ] Age rating 4+, category Education, iPhone screenshots (6.9")
- [ ] Review notes: "No login needed. Email login: any address, a 6-digit code arrives. Account deletion: Profile → Delete account."
- [ ] No placeholder text, no "beta"/"test" wording, no mention of Android in the listing
- [ ] Final pass against https://developer.apple.com/app-store/review/guidelines/
