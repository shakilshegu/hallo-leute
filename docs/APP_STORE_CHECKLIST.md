# App Store checklist (avoid rejection)

Goal: first submission approved. Tick each line before submitting.

## Phase A: app settings ✅ (done 2026-11-27)
- [x] Email-only sign-in (6-digit code), required after onboarding; no guest mode, no Google, so Sign in with Apple is not required (4.8)
- [x] Privacy manifest `ios/Runner/PrivacyInfo.xcprivacy` (no tracking; UserDefaults CA92.1)
- [x] iPhone only (`TARGETED_DEVICE_FAMILY = 1`): no iPad screenshots or iPad review
- [x] Portrait only on iPhone
- [x] `ITSAppUsesNonExemptEncryption = false` (only standard HTTPS)
- [x] Delete account in the app (5.1.1(v)) — Profile → Delete account
- [x] No link to Google Play on iPhone (Rate on Google Play hidden)
- [ ] Sign-up is required (owner's decision, 2026-12-02). Risk under 5.1.1(v): Apple can reject apps that force a login without account-based features. In App Review notes, explain the account saves learning progress and syncs it across devices
- [x] No ads, no tracking: no ATT prompt needed

## Phase B: needs the owner
- [ ] Supabase → Authentication → Sign In / Providers: turn OFF "Allow anonymous sign-ins"
- [ ] App Review needs a demo login: use an email you can read, and give review the steps (or set up a test account)
- [ ] Privacy policy (name / contact email / data region) hosted at halloleute.app
- [ ] Support page URL (halloleute.app)

## Phase C: Apple Developer account active
- [ ] TestFlight on a real iPhone: every screen and button, email sign-up after onboarding, email sign-in, sign out, delete account, notifications permission, offline start
- [ ] App Store Connect: App Privacy answers match PrivacyInfo.xcprivacy and the privacy policy
- [ ] Age rating 4+, category Education, iPhone screenshots (6.9")
- [ ] Review notes: "An account is required: it saves learning progress and syncs it across devices. Sign up after onboarding with any email; a 6-digit code arrives by email (demo inbox: <add>). Account deletion: Profile → Delete account."
- [ ] No placeholder text, no "beta"/"test" wording, no mention of Android in the listing
- [ ] Final pass against https://developer.apple.com/app-store/review/guidelines/
