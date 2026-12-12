## [0.3.0] - 2026-12-13
ARB metadata support, duplicate key detection, and a pure Dart package.

### Breaking
- **Key names change for folders and files with `_`, `-` or `.` in their names.** These names are now converted to camelCase in key prefixes, so `gen-l10n` accepts them:

  | File | Before | Now |
  | --- | --- | --- |
  | `home.page.json` | `homepageTitle` | `homePageTitle` |
  | `home_screen.json` | `home_screenTitle` | `homeScreenTitle` |
  | `user-profile/settings.json` | `user-profileSettingsTitle` (rejected by `gen-l10n`) | `userProfileSettingsTitle` |
  | `Settings/HOME_SCREEN.json` | `SettingsHOME_SCREENTitle` | `settingsHomeScreenTitle` |

  A name that can't become a valid key, such as `1_intro.json`, now stops the run with an error naming the path.

  After upgrading, regenerate the ARB files and run `flutter gen-l10n`. Then update your `AppLocalizations` calls to the new names, for example `AppLocalizations.of(context)!.homepageTitle` → `.homePageTitle`. The analyzer flags every call that still uses an old name.
- Duplicate keys now stop the run with an error naming both sources, instead of the last file silently overwriting the earlier value. This covers keys that clash across files (e.g. `home.json` → `pageTitle` and `home/page.json` → `title`) and within nested objects.
- Non-string values (numbers, booleans, lists, `null`) now stop the run with an error naming the file and key, instead of being copied into the ARB file where `gen-l10n` rejects them.

### Changes
- Every error is now printed as a single `[ERROR]` line, with no stack trace, and the tool exits with code 1. Errors in a JSON file start with the file's path. This includes errors that used to crash with exit code 255: a missing locale folder, a missing or invalid config, and a config option with the wrong type, such as `logging: true  // comment`.
- Added support for ARB metadata: `@key` entries are renamed with the same prefix as their key and their object (description, placeholders) is kept intact. `@@` file-level attributes are dropped.
- Metadata without a matching key now fails with an error naming the file.
- The consistency check no longer reports `@` metadata keys as missing or extra, so metadata can live in the template language only.
- Removed the unused Flutter SDK dependency: the package is now plain Dart and works in non-Flutter projects.
- Added a test suite covering configuration, file discovery, key flattening, metadata, duplicate keys, consistency checks and end-to-end ARB generation.

## [0.2.2] - 2026-07-11
- Added the "logging" option to trun on/off logging.

## [0.2.1] - 2026-07-11
- Added `example/example.dart` and `example/README.md` to satisfy pub.dev's example check.

## [0.2.0] - 2026-07-11
Publishing metadata refresh and logging cleanup.
- Added pub.dev discovery metadata including issue tracker and topics
- Deduplicated skip warnings so a bad JSON file is reported once across generation and consistency checks
- Updated README install examples to match the published version

## [0.1.14] - 2025-09-07
Enhanced CLI functionality and improved documentation.
- Added proper CLI executable configuration for `dart run` and global installation support
- Improved README with clear problem-solution narrative and streamlined documentation
- Enhanced configuration key documentation with detailed explanations
- Fixed executables configuration in pubspec.yaml for proper CLI usage
- Updated Keys class with better documentation and const declarations

## [0.1.13] - 2025-09-07
Fixed executables configuration for proper CLI functionality.
- Corrected executables section in pubspec.yaml to remove invalid path separators
- Enabled proper `dart run json_to_arb` and global CLI installation support

## [0.1.12] - 2025-09-06
Version bump to 0.1.12 for maintenance and compatibility updates.

## [0.1.11] - 2025-09-06
Version bump to 0.1.11 for maintenance and compatibility updates.
## [0.1.0] - 2025-09-05
Initial release of json_to_arb.
Features:
- Converts multiple modular JSON localization files into ARB format for Flutter.
- Automatically merges and flattens nested objects, with file name prefixes for keys.
- Ensures seamless integration with Flutter's official localization system.
- Includes basic utilities and models for localization workflows.
## [0.1.1] - 2025-09-06
Documentation and cleanup update.
- Improved README.md for clarity and developer experience.
- Removed redundant sections and reorganized content.
