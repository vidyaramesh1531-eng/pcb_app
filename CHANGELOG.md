# Changelog

## [1.0.0] - 2026-05-29

### Added
- `lib/llc_utils.dart`: reusable LLC calculation helpers.
- `lib/xlsx_export.dart`: XLSX export helper for extended sweep data.
- `LLCReportPage`: table view of frequency sweep results with clipboard CSV export.
- XLSX export button to save extended report as `llc_extended_report.xlsx`.
- `test/llc_utils_test.dart`: unit tests for helper functions.
- Updated `README.md` with app usage and export instructions.
- Added `excel` and `path_provider` dependencies for workbook export.

### Fixed
- Updated widget test to reflect current app UI.
- Cleaned analyzer warnings and ensured `flutter analyze` passes.
