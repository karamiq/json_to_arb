# json_to_arb

Split your Flutter translations into small JSON files per feature, and let `json_to_arb` merge them into one ARB file per locale for Flutter's official localization (`gen-l10n`).

```
lib/l10n/en/home.json            →  lib/l10n/app_arb/app_en.arb
lib/l10n/en/auth/login.json      →  (merged, keys prefixed)
lib/l10n/ar/...                  →  lib/l10n/app_arb/app_ar.arb
```

`json_to_arb` is a layer on top of `gen-l10n`, not a replacement. You keep `AppLocalizations`, placeholders, plurals and everything else Flutter provides.

## Why

One big `app_en.arb` per language gets hard to manage: merge conflicts, long scrolling, and no clear ownership. With `json_to_arb`:

- **One file per feature:** `login.json`, `profile.json`, and so on, instead of one huge ARB.
- **Fewer merge conflicts:** each developer edits their feature's file.
- **Nested folders:** keys are prefixed from the folder and file path automatically.
- **Safe merging:** duplicate keys stop the run with a clear error instead of being silently overwritten.
- **Metadata support:** `@key` placeholders and descriptions are kept intact for `gen-l10n`.

## Installation

Add it as a dev dependency, since it isn't needed at runtime:

```yaml
dev_dependencies:
  json_to_arb: ^0.3.0
```

Then run:

```
flutter pub get
```

## Configuration

Put the config in `json_to_arb.yaml` at your project root, or in a `json_to_arb:` section at the **root** of `pubspec.yaml` (not under `flutter:`). If `json_to_arb.yaml` exists, it is used.

```yaml
json_to_arb:
  source: lib/l10n            # folder containing one subfolder per locale
  output: lib/l10n/app_arb    # where app_<locale>.arb files are written
  locales:
    - en
    - ar
  logging: true               # optional, defaults to true
```

Enable Flutter's code generation in `pubspec.yaml`:

```yaml
flutter:
  generate: true
```

And point `gen-l10n` at the output folder in `l10n.yaml`:

```yaml
arb-dir: lib/l10n/app_arb
template-arb-file: app_en.arb
output-localization-file: app_localizations.dart
```

`output` in json_to_arb and `arb-dir` in `l10n.yaml` must be the same folder.

## Usage

### 1. Organize your JSON files

```
lib/l10n/
├── en/
│   ├── app.json
│   ├── home.json
│   └── profile/
│       └── settings.json
├── ar/
│   ├── app.json
│   ├── home.json
│   └── profile/
│       └── settings.json
└── app_arb/
    ├── app_en.arb     # generated
    └── app_ar.arb     # generated
```

### 2. Generate the ARB files

```
dart run json_to_arb
```

Or regenerate automatically whenever a JSON file changes:

```
dart run json_to_arb --watch
```

### 3. Generate the Dart code

```
flutter gen-l10n
```

## How keys are named

Each key is prefixed with its folder and file path, in camelCase. Folder and file names in snake_case, kebab-case or with dots are converted to camelCase too. Nested JSON objects are flattened the same way.

| File | JSON | ARB key |
| --- | --- | --- |
| `en/home.json` | `{"title": "Hi"}` | `homeTitle` |
| `en/profile/settings.json` | `{"save": "Save"}` | `profileSettingsSave` |
| `en/auth.json` | `{"login": {"title": "Sign in"}}` | `authLoginTitle` |
| `en/user-profile/home_screen.json` | `{"title": "Hi"}` | `userProfileHomeScreenTitle` |

In your app:

```dart
Text(AppLocalizations.of(context)!.homeTitle)
```

## Placeholders and metadata

Write ARB metadata next to its key, as usual. It is renamed to match the prefixed key and kept intact:

```json
// en/home.json
{
  "greeting": "Hello {name}",
  "@greeting": {
    "placeholders": { "name": { "type": "String" } }
  }
}
```

becomes:

```json
"homeGreeting": "Hello {name}",
"@homeGreeting": { "placeholders": { "name": { "type": "String" } } }
```

Metadata only needs to be in the template locale (usually `en`). Other locales just need the text:

```json
// ar/home.json
{ "greeting": "مرحبا {name}" }
```

File-level attributes such as `@@locale` are ignored, since the tool writes each ARB file's locale itself.

## Errors and warnings

### Errors (the run stops)

Each error is printed as a single line, and the tool exits with code 1. Errors in a JSON file start with the file's path.

**Duplicate key:** two entries produce the same ARB key, either across files or inside one file:

```
[ERROR] Duplicate key "authLoginTitle" (in l10n/en/authLogin.json, already from l10n/en/auth/login.json)
```

Rename one of them.

**Metadata without a key:** for example, a typo such as `"@greting"`:

```
[ERROR] l10n/en/home.json: Metadata "@homeGreting" has no matching key
```

**Non-string value:** every translation must be a string. Numbers, booleans, lists and `null` are rejected instead of being converted, because `gen-l10n` would reject them anyway. Write `"count": "5"` instead of `"count": 5`. The error names the file and key.

**Invalid JSON:** a file that can't be parsed, or whose root isn't an object:

```
[ERROR] l10n/en/home.json: Invalid JSON: Unexpected character (at character 11)
```

**Missing locale folder:** a locale in `locales` has no folder under `source`:

```
[ERROR] Directory not found: l10n/fr
```

**Missing configuration:** if you see `Missing "json_to_arb" section in pubspec.yaml`, make sure the section is at the root of `pubspec.yaml`, not under `flutter:`.

**Wrong option type:** an option has a value of the wrong type. A common cause is a `//` comment, since YAML comments start with `#`:

```
[ERROR] "logging" must be true or false, got String: "true  // Automatically true"
```

### Warnings (the run continues)

**Missing or extra keys:** a locale is missing keys that the first locale has, or has extra ones. Metadata keys (`@...`) are ignored here.

```
[ERROR] Language "ar" missing: homeTitle
```

**Duplicate values:** the same text is used under different keys. This is often intentional, so it's only reported:

```
==================================================
🔄 DUPLICATES - EN
==================================================

📋 #1:
   • extra.json → "firstSecondThirdExtraKey3"
   • 3.json → "firstSecondThird3Key3"

📊 1 duplicate(s) in en
==================================================
```

**Empty files** are skipped with a warning.

## Contributing

Bug reports, ideas and pull requests are welcome on [GitHub](https://github.com/karamiq/json_to_arb):

1. Fork the repository.
2. Create a branch: `git checkout -b feature/my-feature`.
3. Run `dart format .`, `dart analyze` and `dart test`.
4. Open a pull request.
