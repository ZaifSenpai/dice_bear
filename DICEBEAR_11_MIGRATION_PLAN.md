# DiceBear 11.x migration

- [x] Snapshot the 11.x style catalog and option schemas; identify contract changes.
- [x] Separate option models, serialization, HTTP access, and Flutter rendering.
- [x] Use shared base classes only for options supported by every subclass.
- [x] Migrate every style and its options, including ranges, weights, and animation.
- [x] Make random-style requests stable and prevent mismatched style options.
- [x] Preserve compatible legacy APIs where practical; document breaking changes.
- [x] Update the example, README, changelog, and style-license guidance.
- [x] Add schema-based tests, mocked HTTP tests, and representative live checks.
- [x] Run Flutter tests and static analysis.

The public API requires literal commas between list and range values. The
request URI builder preserves those separators while encoding scalar values.

Verification: Flutter analysis, all contract tests including live SVG, JSON and
PNG requests, and the example web build passed.
