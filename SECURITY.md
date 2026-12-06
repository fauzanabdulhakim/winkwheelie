# Security Policy — Wink Wheelie

## Supported Versions

| Version | Security Support |
| :--- | :---: |
| `1.0.x` | Actively supported |
| `< 1.0.0` (archived Spark AR prototype) | Unsupported (end-of-life) |

## Security & Privacy Guarantees

- **100% On-Device Face Processing:** Camera frames are analyzed strictly in volatile device RAM via Google MediaPipe Face Landmarker. No images, videos, landmarks, or biometric templates are written to storage or transmitted over the network.
- **Least-Privilege Permissions:** Production release builds request only `android.permission.CAMERA` and explicitly remove transitive `INTERNET`, `ACCESS_NETWORK_STATE`, and `datatransport` entries.
- **Credential & Keystore Hygiene:** Upload keystores (`*.jks`, `*.keystore`), signing configurations (`key.properties`), certificates, private keys, and release binaries are excluded from version control via `.gitignore` and have never been committed to Git history.

## Reporting a Vulnerability

If you discover a security vulnerability, native memory safety issue, or privacy concern in **Wink Wheelie**:

1. **Do not** disclose exploit details in public issues before a fix is available.
2. Submit a private report via GitHub Security Advisories:
   https://github.com/fauzanabdulhakim/winkwheelie/security/advisories/new
3. Include a clear description of the issue, reproduction steps, application version, and tested device/OS version.

We aim to acknowledge reports within **72 hours** and ship a verified fix in the next patch release.
