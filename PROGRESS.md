# Build Progress — omni_calc_offline

## Phase 1: Shell, DB & MVP
- [x] `pubspec.yaml` configured & `flutter pub get` green
- [x] `lib/database/app_db.dart` (SQLite + memory fallback)
- [x] `lib/main.dart` (14-mode responsive Drawer/Rail + IndexedStack + Global Memory M)
- [x] Mode 6: `unit_cost` + unit tests
- [x] Mode 10: `equation_solver` + unit tests
- [x] Phase 1 `flutter analyze` & `flutter test` green

## Phase 2: Core Calculators
- [x] Mode 1: `basic` (History Tape + SQLite)
- [x] Mode 2: `accounting` (`Decimal`, GT/MU/M+/M-/TAX) + precision tests
- [x] Mode 3: `scientific` (`math_expressions`, DEG/RAD/GRAD, d/dx)
- [x] Mode 5: `matrix` (`equations`, 2x2..5x5, singular guard) + unit tests
- [x] Phase 2 `flutter analyze` & `flutter test` green

## Phase 3: Graphing & Finance/Trade
- [x] Mode 4: `graphing` (`CustomPainter`, zoom/pan, linked from Mode 10)
- [x] Mode 7: `loan` (Flat<->Effective, amortization, early payoff) + unit tests
- [x] Mode 8: `tax_margin` (VAT, WHT, Markup vs Margin, break-even) + unit tests
- [x] Mode 9: `trading_ev` (DCA, fee-adjusted break-even, EV, R:R, liq) + unit tests
- [x] Phase 3 `flutter analyze` & `flutter test` green

## Phase 4: Engineering & Utilities
- [x] Mode 11: `electronics` (Safety banner + Ohm/RC/Battery/Gear/Wire) + unit tests
- [x] Mode 12: `programmer_unit` (BIN/OCT/DEC/HEX, bitwise, units, ADC map) + unit tests
- [x] Mode 13: `split_bill` (Debt simplifier + copy Thai summary) + unit tests
- [x] Mode 14: `date_trip` (Date diff/add + trip fuel comparison) + unit tests
- [x] Phase 4 `flutter analyze` & `flutter test` green

## Phase 5: Polish & Optional Number OCR
- [x] JSON Backup Export/Import for SQLite
- [x] Light/Dark theme toggle persisted locally
- [x] Optional `lib/services/ocr_number_scanner.dart` (`google_mlkit_text_recognition`, `[0-9.,+-]`, tap-to-fill)
- [x] `flutter analyze` (0 error, 0 warning) & `flutter test` (45/45 passed) green
- [x] `flutter build apk --release` green (`app-release.apk`, 81.0 MB)
