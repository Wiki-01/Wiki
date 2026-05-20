# Release signing for Google Play

This project uses an **upload keystore** for release builds — the workflow Google recommends with [Play App Signing](https://support.google.com/googleplay/android-developer/answer/9842756).

- **Google** holds the **app signing key** (used for users’ devices after you enroll).
- **You** hold an **upload key** (prove updates are from you — what Gradle signs with here).

Do **not** commit `upload-keystore.jks`, **`android/key.properties`**, or passwords. Back up the `.jks` and passwords in a password manager — loss means you cannot upload updates unless you appeal a key reset via Play Console.

## 1. Create an upload keystore (once)

Run from **`android/`** (replace `YOUR_ALIAS` etc.):

```bash
cd android

keytool -genkeypair -v \
  -keystore upload-keystore.jks \
  -alias upload \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -storetype JKS \
  -dname "CN=Snake Game, OU=Your Team, O=Your Company, L=City, ST=Region, C=US"
```

`keytool` will prompt for keystore password and key password (they may be the same).

**Note:** JKS on newer JDKs may warn “JKS … considered a security risk” — Flutter/Android still accept `.jks` / `.keystore`; you may use PKCS12 with `-storetype PKCS12` and a `.p12` file if you adjust `storeFile` accordingly.

## 2. Add `android/key.properties`

Copy the template:

```bash
cp android/key.properties.template android/key.properties
```

Edit `android/key.properties`:

| Property       | Meaning |
|----------------|---------|
| `storePassword`| Keystore password |
| `keyPassword` | Private key password (often same as `storePassword`) |
| `keyAlias`    | The `-alias` you used (e.g. `upload`) |
| `storeFile`   | Keystore path **relative to `android/`**, or absolute path |

Example when the file lives in `android/upload-keystore.jks`:

```
storePassword=********
keyPassword=********
keyAlias=upload
storeFile=upload-keystore.jks
```

## 3. Build release

```bash
flutter build apk --release
```

or Play-prefered App Bundle:

```bash
flutter build appbundle --release
```

Outputs:

- APK: `build/app/outputs/flutter-apk/app-release.apk`
- AAB: `build/app/outputs/bundle/release/app-release.aab` (recommended for Play)

## 4. First upload in Play Console

1. Create the app listing and navigate to **Release** → your track.
2. Upload the `.aab`.
3. When prompted, enroll in **Google Play App Signing** and confirm you use an **upload key** (your new keystore). Google manages the signing key shown to devices.

Later updates: keep using the **same upload keystore** (`upload-keystore.jks`). If you enroll app signing incorrectly, recover via Play Console’s key reset flows — not trivial, so backups matter.

## 5. Lost upload key?

Use Play Console → **Setup** → **App signing** to request switching to a new upload certificate (requirements and wait times apply). You never get Google’s signing key exported.

## Fallback without `key.properties`

If `android/key.properties` is missing, the Gradle config still configures the `release` build type but falls back to the **debug** keystore so local clones keep building — **never upload those artifacts to Play**. For store builds you must supply `key.properties` and real upload credential files.
