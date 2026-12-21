# Free Unity Personal setup for Android preview

Unity Personal is free if you meet Unity's current eligibility terms (currently less than USD 200,000 in revenue and funds raised in the last 12 months). Check the official terms before activating: https://unity.com/products/unity-personal

## 1. Activate locally

1. Install Unity Hub from https://unity.com/download.
2. Sign in with your Unity account.
3. Open Unity Hub Settings (or Preferences) -> Licenses.
4. Choose Add license -> Get a free Personal license.
5. Accept Unity's terms and complete activation.
6. Locate the generated license file:
   - Windows: `C:\\ProgramData\\Unity\\Unity_lic.ulf`
   - macOS: `/Library/Application Support/Unity/Unity_lic.ulf`
   - Linux: `~/.local/share/unity3d/Unity/Unity_lic.ulf`

## 2. Add repository Actions secrets

Open the repository Settings -> Secrets and variables -> Actions -> New repository secret.
Create these secrets (never commit them to the repository or paste them into an issue/chat):

- `UNITY_LICENSE`: the complete text contents of `Unity_lic.ulf`
- `UNITY_EMAIL`: the email address used for the Unity account
- `UNITY_PASSWORD`: the Unity account password

Use a strong unique password and enable two-factor authentication on the Unity account. Treat the license file and credentials as sensitive.

## 3. Start the build

Open Actions -> Unity Android Preview -> Run workflow on branch `unity-migration`.
The APK, if the build succeeds, is uploaded as the `Perekupshchik-Unity-preview` artifact.

## Important scope

This workflow currently builds a development preview APK using the repository's PreviewBuild method. It is not yet a verified complete port of game version 5.3. The current build method creates/uses a minimal Preview scene; do not distribute this APK as the finished game. A successful CI run still requires resolving any Unity compile/import errors.
