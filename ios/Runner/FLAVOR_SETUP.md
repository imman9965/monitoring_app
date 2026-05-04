# iOS Flavor Setup

iOS doesn't have product flavors like Android — you create separate **schemes** in Xcode that point to different `Info.plist` files and bundle identifiers.

## Step 1 — Open Xcode

```bash
cd ios && open Runner.xcworkspace
```

## Step 2 — Create two schemes

In Xcode → **Product → Scheme → Manage Schemes**:

1. Duplicate the existing `Runner` scheme twice → name them `user` and `admin`
2. For each scheme, edit the **Run > Build Configuration** to a build configuration matching the flavor (`Debug-user`, `Debug-admin`, etc.)

## Step 3 — Add build configurations

In **Runner project → Info → Configurations**:

- Duplicate `Debug` → `Debug-user` and `Debug-admin`
- Duplicate `Release` → `Release-user` and `Release-admin`

## Step 4 — Per-flavor build settings

Select the `Runner` target and create User-Defined Settings or per-config values for:

| Setting                          | user                          | admin                                |
| -------------------------------- | ----------------------------- | ------------------------------------ |
| `PRODUCT_BUNDLE_IDENTIFIER`      | `com.howdy.attendance`        | `com.howdy.attendance.admin`         |
| `PRODUCT_NAME`                   | `Attendance`                  | `Attendance Admin`                   |
| `INFOPLIST_FILE`                 | `Runner/Info-user.plist`      | `Runner/Info-admin.plist`            |
| `ASSETCATALOG_COMPILER_APPICON_NAME` | `AppIcon-user`            | `AppIcon-admin`                      |

## Step 5 — Run the right flavor

```bash
# User app
flutter run --flavor user -t lib/main_user.dart

# Admin app
flutter run --flavor admin -t lib/main_admin.dart
```

Flutter automatically passes `--flavor user` to Xcode as the scheme name, so it picks the right configuration.

## Files in this folder

- `Info-user.plist` — base plist used by the user (employee) flavor
- `Info-admin.plist` — base plist used by the admin flavor

If you don't yet need per-flavor iOS configs, the existing `Info.plist` works for both — just leave the bundle id the same and skip steps 3–4.
