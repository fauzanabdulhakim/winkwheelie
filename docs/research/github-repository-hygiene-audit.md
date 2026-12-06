# Primary-Source GitHub & Repository Hygiene Audit — `fauzanabdulhakim/winkwheelie`

> **Audit Date:** 2026-12-06  
> **Repository:** `fauzanabdulhakim/winkwheelie` (`git@github.com:fauzanabdulhakim/winkwheelie.git`)  
> **Local HEAD Audited:** `40799192f0930c8577cf2fe8650e29b3bdc1f5ac` (`master`, tag `v1.0.0`)  
> **Scope:** Read-only primary-source audit of GitHub metadata, releases, tags, deployments, environments, GitHub Pages, Actions workflows, full Git history secret/credential/license hygiene, and documentation/codebase accuracy.  
> **Primary Sources Consulted:** Local workspace source files, full Git object database (`git rev-list --all --objects`, `git log --all`), first-party GitHub REST API v3 (`https://api.github.com/repos/fauzanabdulhakim/winkwheelie/...`), and live HTTPS probes to `https://fauzanabdulhakim.github.io/winkwheelie/`.

---

## Executive Summary

| Audit Domain | Verdict | Key Findings |
| :--- | :---: | :--- |
| **Secrets, Keystores & Credentials (Tree + History)** | **PASS (Clean)** | **0 leaked secrets, keystores, private keys, or API tokens** across all 6 commits and 133 unique text blobs. `android/key.properties` and `android/local.properties` have never been committed. Minor local workstation paths appear in 3 tracked docs/legacy files. |
| **Open-Source License & Third-Party Asset IP** | **WARN** | Root `LICENSE` is a valid MIT License, not a proprietary key. However, `legacy/spark_ar/` retains third-party clipart/brand-named textures (e.g., PUBG/Fortnite loot box filename) and 7 `.ttf` fonts inside `.arproj` without provenance/exclusion notice. |
| **GitHub Pages, Deployments & Environments** | **WARN (Partially Broken / Over-exposed)** | `github-pages` environment & deployment `8322767621` actively serve `privacy-policy.html` (HTTP 200) for Google Play Store. However, the site root `https://fauzanabdulhakim.github.io/winkwheelie/` (the deployment `environment_url`) returns **HTTP 404** (no `docs/index.html`), while Jekyll compiles internal docs (`docs/research/*`, `docs/store/*`, `docs/github/*`) into public web pages. |
| **GitHub Metadata ("About"), Releases & Tags** | **NEEDS POLISH** | Metadata, release `v1.0.0`, CI step names, issue/PR templates, and all root docs are currently in **Indonesian** (limiting global GitHub discoverability). Unused repo tabs (`has_wiki: true`, `has_projects: true`) remain enabled; `master` is unprotected; `CHANGELOG.md` still places `v1.0.0` Play Store work under `[Unreleased]`. |
| **Documentation vs. Source Code Accuracy** | **WARN (3 Factual Discrepancies)** | `README.md` overstates iOS native AR support (iOS has no native MediaPipe bridge; falls back to tap mode), contradicts `pubspec.yaml` on minimum Flutter/Dart SDK (`>= 3.24` vs `sdk: ^3.14.0`), uses a static shields.io CI badge instead of a live GitHub Actions status badge, and describes the horizontal mirror button as "camera flip". |

> **Methodology Note on GitHub CLI vs. REST API:** `gh api` failed in the audit shell with `x509: certificate signed by unknown authority` because Go on Windows ignores `SSL_CERT_FILE` when running behind the local TLS proxy (`127.0.0.1:49230`). All first-party GitHub REST API v3 endpoints were queried directly over HTTPS via Python `urllib.request` using the environment's `SSL_CERT_FILE` CA bundle with full TLS verification enabled. Consequently, `GET /repos/fauzanabdulhakim/winkwheelie/pages` returned HTTP 404 (unauthenticated GitHub Pages config requires repo admin auth), so live GitHub Pages behavior was verified via `has_pages: true`, deployment `8322767621`, workflow run `47624905299`, and direct HTTPS probes.

---

## 1. GitHub Repository Metadata ("About") & Repository Settings

**Primary Sources:**
- `GET https://api.github.com/repos/fauzanabdulhakim/winkwheelie` (HTTP 200)
- `GET https://api.github.com/repos/fauzanabdulhakim/winkwheelie/topics` (HTTP 200)
- `GET https://api.github.com/repos/fauzanabdulhakim/winkwheelie/branches` (HTTP 200)
- `GET https://api.github.com/repos/fauzanabdulhakim/winkwheelie/languages` (HTTP 200)
- `GET https://api.github.com/repos/fauzanabdulhakim/winkwheelie/labels` (HTTP 200)

### 1.1 Current Remote State

| Field | Current Value | Assessment |
| :--- | :--- | :--- |
| `full_name` | `fauzanabdulhakim/winkwheelie` | Clean, matches `git remote -v` and package name. |
| `visibility` / `private` | `public` (`false`) | Public open-source repository. |
| `default_branch` | `master` (`protected: false`) | Unprotected default branch. Note `.github/workflows/flutter-ci.yml:5,7` already supports `[master, main]`. |
| `description` | `"Game AR 2D endless runner sepeda tanpa sentuh yang dikendalikan kedipan mata secara real-time! Dibangun dengan Flutter, Flame Engine, dan Native CameraX + MediaPipe Face Landmarker (100% privasi on-device & siap Android 16 KB page size)."` (242 chars) | Accurate technically, but written in **Indonesian**. An English draft already exists in `docs/github/about-and-release.md:26` (223 chars). |
| `homepage` | `https://fauzanabdulhakim.github.io/winkwheelie/privacy-policy.html` | Live (HTTP 200), but points directly to the privacy policy file instead of a landing page (and the Pages root `/` is HTTP 404). |
| `topics` (15) | `android`, `augmented-reality`, `blink-detection`, `camerax`, `clean-architecture`, `dart`, `endless-runner`, `face-tracking`, `flame-engine`, `flutter`, `kotlin`, `mediapipe`, `mobile-game`, `mvvm`, `privacy-first` | Clean, well-chosen English kebab-case topics (within GitHub's 20-topic limit). |
| `license` | `MIT License` (`spdx_id: "MIT"`) | Detected properly from root `LICENSE`. |
| `has_issues` | `true` (`open_issues_count: 0`, 0 total issues, 0 PRs) | Active; all 13 labels exist, including `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix` referenced by `AGENTS.md:9` and `.github/ISSUE_TEMPLATE/*.yml`. |
| `has_wiki` | `true` | **Unused** — consider disabling to declutter repository navigation. |
| `has_projects` | `true` | **Unused** — consider disabling to declutter repository navigation. |
| `has_pages` | `true` | **Active** (serves `privacy-policy.html` for Google Play Console; see Section 3). |
| `has_discussions` | `false` | Disabled (appropriate for current repo size). |
| `has_downloads` | `false` | Disabled. |
| `archived` / `disabled` | `false` / `false` | Active repository. |
| `languages` | `Dart` (174,236 B / 89.1%), `Kotlin` (19,283 B / 9.9%), `JavaScript` (1,106 B / 0.6%), `Swift` (904 B / 0.5%), `Objective-C` (38 B / <0.1%) | Notice `JavaScript` comes solely from `legacy/spark_ar/scripts/script.js`. |
| `size` | `11,835 KB` (~11.6 MB) | Driven primarily by `face_landmarker.task` (3.58 MiB), `assets/` WAV audio & PNGs, `store_assets/`, and `legacy/spark_ar/` unoptimized PNGs. |
| `created_at` / `pushed_at` | `2020-01-30T06:32:09Z` / `2026-12-06T07:49:20Z` | Original 2020 Spark AR repo rewritten in 2026. |

---

## 2. Releases & Tags Audit

**Primary Sources:**
- `GET https://api.github.com/repos/fauzanabdulhakim/winkwheelie/releases` (HTTP 200)
- `GET https://api.github.com/repos/fauzanabdulhakim/winkwheelie/tags` (HTTP 200)
- `git ls-remote origin`, `git log --all --oneline --decorate`

### 2.1 Existing Tags (1)

| Tag | Target Commit SHA | Matches `HEAD` (`master`) | Notes |
| :--- | :--- | :---: | :--- |
| `v1.0.0` | `40799192f0930c8577cf2fe8650e29b3bdc1f5ac` | Yes | Only tag in local & remote repos. |

### 2.2 Existing Releases (1)

- **Release ID:** `470962108` (`https://github.com/fauzanabdulhakim/winkwheelie/releases/tag/v1.0.0`)
- **Tag / Target:** `v1.0.0` → `master`
- **Title:** `Wink Wheelie v1.0.0 - Rilis Perdana Flutter + Flame + Native MediaPipe AR`
- **Status:** `draft: false`, `prerelease: false`, `immutable: false`
- **Timestamps:** `created_at: 2026-12-06T07:47:08Z`, `published_at: 2026-12-06T06:36:19Z`, `updated_at: 2026-12-06T07:54:15Z` (the earlier `published_at` indicates the `v1.0.0` tag was re-pointed to commit `4079919` after initial publication).
- **Attached Assets:** `[]` (0 uploaded binary assets; only auto-generated GitHub source `.zip` / `.tar.gz`).
- **Body Quality & Language:** Well-structured Markdown summarizing features and verification metrics (`flutter analyze`: 0 issues, `flutter test`: 24/24, AAB R8 build, 16 KB ELF alignment), **written entirely in Indonesian**.
- **Version Drift Defect:** Both git tag `v1.0.0` and GitHub Release `v1.0.0` already include all Google Play Store 2026 changes from commit `4079919`, yet `CHANGELOG.md:5-20` still categorizes those exact changes under `## [Unreleased] — Persiapan Rilis Google Play Store` instead of `## [1.0.0] - 2026-12-06`.

---

## 3. Deployments, Environments, GitHub Pages & Actions Workflows

**Primary Sources:**
- `GET https://api.github.com/repos/fauzanabdulhakim/winkwheelie/deployments` (HTTP 200)
- `GET https://api.github.com/repos/fauzanabdulhakim/winkwheelie/deployments/8322767621/statuses` (HTTP 200)
- `GET https://api.github.com/repos/fauzanabdulhakim/winkwheelie/environments` (HTTP 200)
- `GET https://api.github.com/repos/fauzanabdulhakim/winkwheelie/actions/workflows` (HTTP 200)
- `GET https://api.github.com/repos/fauzanabdulhakim/winkwheelie/actions/runs?per_page=20` (HTTP 200)
- `GET https://api.github.com/repos/fauzanabdulhakim/winkwheelie/actions/runs/47624732930/jobs` (HTTP 200)
- `GET https://api.github.com/repos/fauzanabdulhakim/winkwheelie/actions/runs/47624905299/jobs` (HTTP 200)
- Direct HTTPS probes to `https://fauzanabdulhakim.github.io/winkwheelie/*`
- `.github/workflows/flutter-ci.yml:1-30`

### 3.1 Inventory & Health Assessment

| Resource Type | Name / ID | Current State | Necessary? | Findings & Issues |
| :--- | :--- | :--- | :---: | :--- |
| **Workflow** | `Flutter CI` (`id: 442780490`, `.github/workflows/flutter-ci.yml`) | `active`; Run `47624732930` on `4079919` → `success` (1m 36s) | **Yes (Keep)** | Healthy and passing (`flutter pub get`, `flutter analyze`, `flutter test --reporter expanded`). Job/step names are currently in Indonesian. Does not run `dart format --output=none --set-exit-if-changed` or Android Gradle build check. |
| **Workflow (Dynamic)** | `pages-build-deployment` (`id: 442781989`, `dynamic/pages/pages-build-deployment`) | `active`; Run `47624905299` on `4079919` → `success` (Jekyll `v1.0.13`) | **Conditional (Fix or Replace)** | Auto-managed by GitHub Pages branch deploy (`master:/docs`). Triggers a Jekyll build on every push to `master` even when `docs/` has not changed, and compiles internal Markdown docs into public HTML pages. |
| **Environment** | `github-pages` (`id: 29741187081`, custom branch policy) | Active (`created_at: 2026-12-06T07:51:25Z`) | **Conditional (Tied to Pages)** | Auto-created by GitHub Pages. Cannot be cleanly kept without Pages, and should not be deleted if Google Play Console relies on `fauzanabdulhakim.github.io/winkwheelie/privacy-policy.html`. |
| **Deployment** | `8322767621` (`environment: github-pages`, `sha: 4079919`) | Latest status `24071559683`: `success`; `environment_url: https://fauzanabdulhakim.github.io/winkwheelie/` | **Conditional (Broken Root URL)** | **Broken UX:** Clicking "View deployment" in GitHub's sidebar opens `https://fauzanabdulhakim.github.io/winkwheelie/`, which returns **HTTP 404** because no `docs/index.html` or `docs/index.md` exists! |

### 3.2 Live GitHub Pages Exposure Audit (Direct HTTPS Probes)

| URL Probed | HTTP Status | Served Content | Risk / Issue |
| :--- | :---: | :--- | :--- |
| `https://fauzanabdulhakim.github.io/winkwheelie/privacy-policy.html` | **200 OK** | `docs/privacy-policy.html` (Indonesian + English summary) | **Required** by `lib/presentation/widgets/privacy_disclosure_dialogs.dart:6-7` (`kPrivacyPolicyUrl`), repo `homepage`, and Google Play Store Console. |
| `https://fauzanabdulhakim.github.io/winkwheelie/` | **404 Not Found** | GitHub Pages 404 error page | **Broken landing page** & broken `environment_url` in GitHub Deployments sidebar. |
| `https://fauzanabdulhakim.github.io/winkwheelie/store/play-store-aso-seo.html` | **200 OK** | Jekyll-rendered HTML (19,767 B) of `docs/store/play-store-aso-seo.md` | **Unintended publication** of internal ASO/marketing notes as a public website page. |
| `https://fauzanabdulhakim.github.io/winkwheelie/github/about-and-release.html` | **200 OK** | Jekyll-rendered HTML (11,536 B) of `docs/github/about-and-release.md` | **Unintended publication** of internal GitHub release copy-paste guide. |
| `https://fauzanabdulhakim.github.io/winkwheelie/research/audit-kesiapan-play-store.html` | **200 OK** | Jekyll-rendered HTML (112,505 B) of `docs/research/audit-kesiapan-play-store.md` | **Unintended publication** of internal audit notes (including a local Windows workstation path on lines 362 & 369). |

### 3.3 Recommendation on Deployments / Pages
Do **not** blindly delete the `github-pages` environment or disable GitHub Pages unless `kPrivacyPolicyUrl` (`lib/presentation/widgets/privacy_disclosure_dialogs.dart:6-7`) and the Google Play Console Privacy Policy URL are migrated to another HTTPS host first. Instead, choose one of two clean paths:
1. **Recommended (Keep Pages for Play Store Privacy Policy, Fix Properly):**
   - Switch GitHub Pages source from **Deploy from a branch (`master:/docs`)** to **GitHub Actions** with a minimal workflow triggered only on changes to a dedicated static web folder (e.g., `site/` or `docs/site/` containing only `index.html` and `privacy-policy.html`), **OR** add a `docs/.nojekyll` file + clean `docs/index.html` landing page/redirect so Jekyll stops rendering internal `docs/**/*.md` files into web pages and `/` no longer returns HTTP 404.
2. **Alternative (Disable Pages Completely):**
   - Host the privacy policy elsewhere (or rely on a raw/external HTTPS URL if acceptable to Play Store), disable GitHub Pages, then remove the `github-pages` environment and deployment `8322767621` via API, and clear/update the repo `homepage`.

---

## 4. Secrets, Keystores, Licenses & Credentials Audit (Current Tree + Full Git History)

**Primary Sources:**
- `git rev-list --all --objects` (all 6 commits: `81b8ca0`, `c44b726`, `aefaf0a`, `0b11f0a`, `902f04d`, `4079919`)
- Full content regex scan of **133 unique non-binary blobs** across all commits
- `git status --ignored -s` and recursive filesystem scan including ignored files
- `.gitignore:1-64`, `android/.gitignore:1-14`, `ios/.gitignore:1-34`
- `android/app/build.gradle.kts:1-109`, `android/gradle.properties:1-6`, `android/key.properties.example:1-16`, `android/local.properties:1-5`
- `ios/Runner.xcodeproj/project.pbxproj`, `ios/Runner/Info.plist:1-72`
- `LICENSE:1-21`

### 4.1 Sensitive Filename Scan (Entire Git History)

Scanning every object ever committed in `git rev-list --all --objects` against patterns for `.jks`, `.keystore`, `.p12`, `.pfx`, `.pem`, `.key`, `.env`, `.aab`, `.apk`, `.ipa`, `.crt`, `.cer`, `.der`, `key.properties`, `local.properties`, `google-services.json`, `GoogleService-Info.plist`, `*secret*`, `*credential*`, `*license*`, `*token*`, `*password*`:

- **Total matches in full Git history:** **2 benign files only**:
  1. `LICENSE` (blob `56a0b22a`) — standard open-source **MIT License** (`Copyright (c) 2026 ZanTech (Fauzan Abdul Hakim)`), not a proprietary or commercial license key.
  2. `android/key.properties.example` (blob `013c92bd`) — sanitized template with placeholders `GANTI_DENGAN_PASSWORD_KEYSTORE`, `GANTI_DENGAN_PASSWORD_KEY`, `keyAlias=upload`, `storeFile=C:/keys/winkwheelie-upload-keystore.jks`.
- **Keystores / Secrets ever committed:** **0**. No `.jks`, `.keystore`, `.p12`, `.pfx`, `.pem`, `.key`, `key.properties`, `local.properties`, `.env`, `google-services.json`, `GoogleService-Info.plist`, `.aab`, `.apk`, or `.ipa` has ever entered Git history. **No `git filter-repo` history rewrite is required for secret removal.**

### 4.2 Content Scan Across All 133 Historical Text Blobs

Scanning all 133 unique text blobs ever committed for private keys (`BEGIN ... PRIVATE KEY`), GitHub tokens (`ghp_`/`github_pat_`), AWS keys (`AKIA...`), Google API keys (`AIza...`), Stripe/OpenAI keys, signing credentials, passwords, emails, and hardcoded local paths:

- **Private keys / API keys / tokens / real passwords:** **0 findings**.
- **Signing config verification (`android/app/build.gradle.kts:11-65`):**
  - Reads `android/key.properties` dynamically at build time if present; otherwise logs a warning and falls back to Android's debug signing key for local builds. Zero hardcoded passwords or paths.
- **iOS signing verification (`ios/Runner.xcodeproj/project.pbxproj:349-589`):**
  - Uses `CODE_SIGN_STYLE = Automatic`, generic `"iPhone Developer"`, `PRODUCT_BUNDLE_IDENTIFIER = com.zantech.winkwheelie`, and **no `DEVELOPMENT_TEAM` ID** or provisioning profile UUIDs leaked.
- **Low-Severity Finding — Local Workstation Path Leaks in Tracked Files:**
  1. `docs/research/audit-kesiapan-play-store.md:362,369` — exposed a local Windows workstation keystore example path (`C:\Users\<redacted>\keys\winkwheelie-upload-keystore.jks`, which was also published live on GitHub Pages).
  2. `docs/research/audit-dan-migrasi-project-ar.md:5,38,49,125,254` — exposed local Windows paths (`<local-drive>\...\game_blink_sparkAr` and `C:/Users/<redacted>/AppData/Local/Temp/...`).
  3. `legacy/spark_ar/scripts/tsconfig.json:1` — auto-generated Spark AR file containing `"baseUrl":"C:/Users/<redacted>/AppData/Local/Temp/.../skylight-typedefs"`.
  - **Recommendation:** Replace personal usernames/paths in documentation with generic placeholders (e.g., `/path/to/secure/winkwheelie-upload-keystore.jks`).

### 4.3 Local Ignored Files & `.gitignore` Protection Audit

From `git status --ignored -s` and recursive disk scan, local sensitive/artifact files currently on disk:

| Local File | Tracked? | Ignored By | Status |
| :--- | :---: | :--- | :--- |
| `android/local.properties` | No | `.gitignore:57` & `android/.gitignore:6` | **Protected** (contains local Flutter & Android SDK paths). |
| `build/app/outputs/bundle/release/app-release.aab` (and `intermediary-bundle.aab`) | No | `.gitignore:33` (`/build/`) | **Protected** while inside `/build/`. |
| `ios/Flutter/ephemeral/flutter_native_integration.env` | No | `ios/.gitignore:22` (`Flutter/ephemeral/`) | **Protected**. |
| `android/key.properties` | Does not exist on disk | `.gitignore:56` & `android/.gitignore:12` | **Protected** when created. |

**`.gitignore` Hardening Gaps (Low Risk, Easy Fix):**
Root `.gitignore:50-64` already blocks `*.jks`, `*.keystore`, `*.p12`, `*.pem`, `*.key`, `key.properties`, `local.properties`, `.env`, `.env.*`, `google-services.json`, `GoogleService-Info.plist`, `*credentials*.json`, `*service-account*.json`, and `android/app/upload-keystore*`. However, it does **not** yet explicitly block:
- `*.aab`, `*.apk`, `*.ipa` (protects against accidental commits if release binaries are copied outside `/build/`)
- `*.pfx`, `*.cer`, `*.crt`, `*.mobileprovision` (Windows/Apple signing certificates and provisioning profiles)
- `*.secret`, `secrets.*`

### 4.4 Open-Source License vs. Legacy Third-Party Assets (`legacy/spark_ar/`)

- `LICENSE:1-21` places the entire repository under the **MIT License**.
- However, `legacy/spark_ar/` (archived from commit `c44b726` and moved in `aefaf0a`) still ships in the public tree with assets whose filenames strongly indicate third-party / copyrighted origin:
  - `legacy/spark_ar/textures/92067-box-turquoise-playerunknowns-green-fortnite-loot-battlegrounds.png` (references PUBG & Fortnite)
  - `legacy/spark_ar/textures/pregos-e-parafusos-em-png-queroimagem-ceiça-crispim (2).png` (third-party Brazilian clipart site attribution)
  - `legacy/spark_ar/textures/clipart-banana-pile-banana-4.png` (third-party clipart)
  - `legacy/spark_ar/blink-game-tutorial.arproj` (699.2 KB ZIP bundling 7 `.ttf` fonts, per `docs/research/audit-dan-migrasi-project-ar.md:15,23`)
- Additionally, `legacy/spark_ar/scripts/script.js` skews GitHub's repository language bar to include `JavaScript (0.6%)`.
- **Recommendation:** Either remove `legacy/spark_ar/` from the active branch (it remains preserved in commit `c44b726` / `aefaf0a` if needed, or can be tagged before removal) or explicitly strip third-party textures/fonts and add a license scope note clarifying that MIT covers original source/assets only.

---

## 5. Documentation, Language & Technical Fact-Check Audit

### 5.1 Language & Professionalism Audit of All Repo Documentation

| File | Current Language | Professional Quality | Issues Found |
| :--- | :--- | :--- | :--- |
| `README.md` | Indonesian | High layout polish | Indonesian-only; 3 factual inaccuracies vs. code (Section 5.2); static CI badge (`README.md:13`); mentions `legacy/spark_ar/` & internal docs. |
| `CHANGELOG.md` | Indonesian | Good Keep-a-Changelog format | Indonesian-only; **version mismatch**: `4079919` Play Store changes are under `[Unreleased]` (`CHANGELOG.md:5`) even though tag & GitHub Release `v1.0.0` already point to `4079919`. |
| `CONTRIBUTING.md` | Indonesian | Clear & concise | Indonesian-only; mandates Indonesian code comments (`CONTRIBUTING.md:10`), which conflicts if targeting global English contributors. |
| `SECURITY.md` | Indonesian | Clear & responsible disclosure | Indonesian-only; otherwise clean and links directly to `security/advisories/new`. |
| `PRIVACY_POLICY.md` | Indonesian + English summary (`L88-95`) | Thorough & accurate | Accurate against code (`SharedPreferences` keys, zero `INTERNET` in release manifest); primary body is Indonesian with brief English summary. |
| `docs/privacy-policy.html` | Indonesian + English summary (`L112-121`) | Clean responsive HTML | `<html lang="id">`; primary text is Indonesian. Matches `PRIVACY_POLICY.md` and `lib/presentation/widgets/privacy_disclosure_dialogs.dart`. |
| `docs/github/about-and-release.md` | Indonesian (+ 1 English About option `L26`) | Internal helper doc | Internal copy-paste checklist; currently published publicly on GitHub Pages via Jekyll! |
| `docs/store/play-store-aso-seo.md` | Bilingual (ID + EN) | Internal ASO marketing doc | Currently published publicly on GitHub Pages via Jekyll. |
| `docs/research/audit-kesiapan-play-store.md` | Indonesian | Detailed audit | Contained local workstation paths (`L6,362,369`); published publicly on GitHub Pages. |
| `docs/research/audit-dan-migrasi-project-ar.md` | Indonesian | Detailed historical audit | Contained local workstation paths (`L5,38,49,125,254`). |
| `.github/workflows/flutter-ci.yml` | Indonesian job/step names | Working CI | Job/step labels in Indonesian (`Analisis Statis & Pengujian TDD`, etc.). |
| `.github/ISSUE_TEMPLATE/bug_report.yml` | Indonesian | Good YAML form | Labels `["bug", "needs-triage"]` exist on GitHub; text is Indonesian. |
| `.github/ISSUE_TEMPLATE/feature_request.yml` | Indonesian | Good YAML form | Labels `["enhancement", "needs-triage"]` exist on GitHub; text is Indonesian. |
| `.github/PULL_REQUEST_TEMPLATE.md` | Indonesian | Good checklist | Indonesian-only. |
| `AGENTS.md` & `docs/agents/*.md` | Indonesian | Internal AI agent workflow | Note `docs/agents/issue-tracker.md:19` and `docs/agents/triage-labels.md:5` still reference `mattpocock/skills` template text. |

### 5.2 Ground-Truth Technical Verification (Codebase vs. Docs)

Every major technical fact verified directly from primary source files:

| Technical Fact | Verified Ground Truth (Primary Source) | Matches Current `README.md` / Release? |
| :--- | :--- | :---: |
| **Package / Application ID** | `com.zantech.winkwheelie` (`android/app/build.gradle.kts:19,29`; `ios/Runner.xcodeproj/project.pbxproj:386,567,589`; `lib/data/datasources/native_vision_channel.dart:12,14`) | **Yes** |
| **App Version** | `1.0.0+1` (`pubspec.yaml:19`) | **Yes** |
| **Dart / Flutter SDK** | `pubspec.yaml:22` requires `sdk: ^3.14.0` (verified locally: `Flutter 3.50.1`, `Dart 3.14.0`, `DevTools 2.61.0`) | **NO (Mismatch)** — `README.md:111` claims `Flutter SDK >= 3.24`, which contradicts `pubspec.yaml:22` (`sdk: ^3.14.0` requires Flutter 3.50+). |
| **Direct Dependencies (`pubspec.yaml` / `pubspec.lock`)** | `flame: ^1.22.0` (locked `1.38.2`), `audioplayers: ^6.1.0` (locked `6.8.1`), `shared_preferences: ^2.3.3` (locked `2.5.6`), `material_ui: ^1.1.0` (locked `1.12.0`), `cupertino_icons: ^1.0.8` (locked `1.0.9`), dev: `flutter_lints: ^6.0.0` (locked `6.0.0`) | **Yes** (`Flame 1.38` badge matches locked `1.38.2`). |
| **Android Build Toolchain** | AGP `9.3.1`, Kotlin `2.4.20` (`android/settings.gradle.kts:22-23`), Gradle `9.5.0` (`android/gradle/wrapper/gradle-wrapper.properties:5`), `compileSdk = 36`, `targetSdk = 36`, `ndkVersion = "28.2.13676358"` (`FlutterExtension.kt:23,34,42`), `minSdk = 28`, Java/JVM `17` (`android/app/build.gradle.kts:24-32,91`) | **Yes** |
| **Android Native Vision Stack** | CameraX `1.4.1` (`camera-core`, `camera-camera2`, `camera-lifecycle`), `com.google.mediapipe:tasks-vision:1.3.0`, `guava:32.1.3-android` (`android/app/build.gradle.kts:101-108`), `useLegacyPackaging = false` (`L84`), `debugSymbolLevel = "SYMBOL_TABLE"` (`L76`), R8 minification & resource shrinking enabled (`L67-72`), `face_landmarker.task` = `3,758,596 bytes` (`3.58 MiB`) | **Yes** |
| **iOS Native AR Support** | `ios/Runner/AppDelegate.swift:1-16` is the default Flutter template with **no** `MethodChannel`/`EventChannel` handler for `com.zantech.winkwheelie/vision_control`. On iOS, `NativeVisionChannel.startTracking()` (`lib/data/datasources/native_vision_channel.dart:65-70`) catches `MissingPluginException` and gracefully falls back to Tap Mode (`IPHONEOS_DEPLOYMENT_TARGET = 15.0`). | **NO (Overstated)** — `README.md:29` claims native on-device MediaPipe blink detection runs on *"Android & iOS"*. It must clarify: **Native AR blink detection on Android; automatic Tap Mode fallback on iOS**. |
| **Camera Flip Button Behavior** | `ArBlinkStatusBar` (`lib/presentation/widgets/camera_ar_preview.dart:181-193`) + `GameViewModel.toggleFlipCameraHorizontal()` (`lib/presentation/viewmodels/game_viewmodel.dart:172-176`) toggles **horizontal mirroring** (`Transform.flip(flipX: true)`), NOT switching between front and rear physical cameras. | **Imprecise** — `README.md:40` says `"tombol flip kamera"` without clarifying it is a horizontal mirror flip toggle. |
| **Permissions (Release Build)** | Main manifest declares only `android.permission.CAMERA` with `required="false"` for camera/autofocus/front features and `android:allowBackup="false"` (`android/app/src/main/AndroidManifest.xml:3-19`). Release manifest strips transitive `INTERNET`, `ACCESS_NETWORK_STATE`, and `com.google.android.datatransport` services/receivers via `tools:node="remove"` (`android/app/src/release/AndroidManifest.xml:9-26`). | **Yes** |
| **Gameplay & Environment** | 5 day phases (`morning`, `noon`, `afternoon`, `dusk`, `night`) and 5 weather types (`clear`, `windy`, `rain`, `snow`, `sandstorm`) (`lib/domain/entities/environment_state.dart:2-23`); BGM + 6 SFX (`jump`, `land`, `score` x2 pool, `gameover`, `new_record`, `button`) with `AndroidAudioFocus.gain` (BGM) vs `AndroidAudioFocus.none` (SFX) (`lib/data/repositories/asset_audio_repository.dart:17-92`); 6 cyclist sprites (`cyclist_pedal_1..4`, `cyclist_jump`, `cyclist_land`) and 4 obstacles (`banana`, `road_spikes`, `traffic_cone`, `wooden_box`). | **Yes** |
| **Automated Test Suite** | **24 tests across 5 files** (`blink_detector_test.dart`: 5, `environment_director_test.dart`: 3, `game_engine_test.dart`: 8, `game_viewmodel_test.dart`: 6, `widget_test.dart`: 2). Last CI run `47624732930` on `4079919` passed both `flutter analyze` and `flutter test --reporter expanded`. | **Yes** |
| **CI Badge in README** | `README.md:13` embeds a **static** `img.shields.io` badge (`CI-Flutter_Analyze_%26_Test-2563EB`) rather than the live GitHub Actions badge `https://github.com/fauzanabdulhakim/winkwheelie/actions/workflows/flutter-ci.yml/badge.svg`. | **Defect** — static badge never reflects build failures. |

---

## 6. Prioritized Cleanup & Remediation Roadmap

### Priority 1 — High (Broken Public UX & Open-Source Legal Hygiene)
1. **Fix GitHub Pages 404 Root & Stop Publishing Internal Markdown Docs:**
   - Either add `docs/.nojekyll` + a clean English `docs/index.html` (or redirect to `privacy-policy.html`) **or** migrate GitHub Pages to a GitHub Actions workflow publishing only a dedicated `site/` directory (`index.html` + `privacy-policy.html`), keeping `https://fauzanabdulhakim.github.io/winkwheelie/privacy-policy.html` intact for Google Play Console and `kPrivacyPolicyUrl`.
2. **Resolve Third-Party Legacy Assets Under MIT License (`legacy/spark_ar/`):**
   - Remove third-party copyrighted clipart/brand textures (`92067-box-turquoise-playerunknowns-green-fortnite-loot-battlegrounds.png`, `pregos-e-parafusos-...`, `clipart-banana-pile-banana-4.png`) and `legacy/spark_ar/scripts/tsconfig.json` (or archive/remove `legacy/spark_ar/` from `master`) so the MIT-licensed tree contains only clean, original assets and accurate language statistics.

### Priority 2 — Medium (Factual Accuracy, Version Consistency & Global English Polish)
3. **Fix 3 Factual Discrepancies & Static CI Badge in `README.md`:**
   - Correct platform support: explicitly state **Android native MediaPipe AR blink detection** + **iOS automatic Tap Mode fallback**.
   - Align prerequisite SDK version with `pubspec.yaml:22` (`Dart >= 3.14.0` / `Flutter >= 3.50.0`) or relax `pubspec.yaml` constraint if older Flutter is genuinely tested.
   - Clarify the HUD flip icon as a **horizontal mirror flip toggle**.
   - Replace the static shields.io CI badge with the live GitHub Actions workflow badge (`https://github.com/fauzanabdulhakim/winkwheelie/actions/workflows/flutter-ci.yml/badge.svg`).
4. **Reconcile `CHANGELOG.md` with Tag & Release `v1.0.0`:**
   - Move the items currently under `## [Unreleased]` (`CHANGELOG.md:5-20`) into `## [1.0.0] - 2026-12-06` (since commit `4079919` is already tagged and released as `v1.0.0`).
5. **Standardize Public GitHub Metadata & Docs Language (if targeting international English audience):**
   - Update GitHub `About` description, Release `v1.0.0` title/body, `README.md`, `CHANGELOG.md`, `CONTRIBUTING.md`, `SECURITY.md`, `.github/workflows/flutter-ci.yml` step names, and `.github/` Issue/PR templates to polished English (while optionally keeping bilingual Indonesian/English sections in `PRIVACY_POLICY.md` and `docs/privacy-policy.html` for Google Play `id-ID` + `en-US` compliance).

### Priority 3 — Low (Security Hardening & Repository Polish)
6. **Sanitize Local Workstation Paths in Tracked Docs:**
   - Replace local Windows workstation paths in `docs/research/audit-kesiapan-play-store.md` and `docs/research/audit-dan-migrasi-project-ar.md` with generic placeholder paths.
7. **Harden Root `.gitignore`:**
   - Add `*.aab`, `*.apk`, `*.ipa`, `*.pfx`, `*.cer`, `*.crt`, and `*.mobileprovision` to root `.gitignore`.
8. **Declutter GitHub Repository Settings:**
   - Disable unused Wiki (`has_wiki: false`) and Projects (`has_projects: false`) tabs on GitHub.
   - Optionally enable branch protection / ruleset on `master` requiring the `Flutter CI` status check to pass before merge.
