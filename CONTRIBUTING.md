# Contributing to Wink Wheelie

Thank you for your interest in contributing to **Wink Wheelie** (`com.zantech.winkwheelie`)!

## Engineering Standards

This repository follows strict software engineering and privacy principles:

- **Clean Architecture + MVVM:** Maintain strict boundaries between `domain/` (pure Dart with zero Flutter dependencies), `data/`, and `presentation/`.
- **Test-Driven Development (TDD):** Bug fixes and new domain or ViewModel behaviors must include unit or widget tests under `test/`.
- **On-Device Privacy First:** Do not introduce unnecessary permissions (`INTERNET`, `RECORD_AUDIO`, location, `AD_ID`) or third-party tracking/analytics SDKs into production release manifests.
- **Zero Secrets in Git:** Never stage or commit upload keystores (`*.jks`, `*.keystore`), `android/key.properties`, `android/local.properties`, certificates, `.env` files, or release binaries (`*.aab`, `*.apk`, `*.ipa`).

## Pull Request Workflow

1. Fork the repository and create a feature or fix branch from `master`:
   ```bash
   git checkout -b feat/your-feature-name
   ```
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Implement your changes along with corresponding unit or widget tests.
4. Run all verification checks locally before opening a pull request:
   ```bash
   flutter analyze
   flutter test
   ```
5. Double-check `git status` to ensure no local configuration, keystore, or build artifacts are staged.
6. Open a pull request with a clear summary of your changes and link any related issue.

## Reporting Bugs & Requesting Features

Please use the structured forms in [GitHub Issues](https://github.com/fauzanabdulhakim/winkwheelie/issues) so device details, OS/Flutter versions, and reproduction steps are clearly documented.
