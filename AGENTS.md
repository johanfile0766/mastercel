# Project Rules: omni_calc_offline

## Stack & Environment
- Framework: Flutter (Dart SDK >= 3.4), Material 3 Dark default theme.
- Target: 100% Offline Android-first (must also compile/run safely on Windows/Web via in-memory DB fallback).
- Required packages: `sqflite`, `path`, `decimal`, `math_expressions`, `equations`, `fl_chart`.

## Hard Constraints (Never Violate)
1. **Offline Only (Phases 1–4):** Zero HTTP/network calls. Zero camera/OCR permissions until Phase 5.
2. **Excluded Scope:** NEVER add Nutrition, Fitness, BMR, TDEE, Calorie, or 1RM features.
3. **Money & Financial Precision:**
   - Use `Decimal` (package `decimal`) for ALL Accounting, Tax, Loan, and financial arithmetic. NEVER use raw `double` for currency operations.
   - Format financial, tax, EV, and Unit Cost outputs to exactly **3 decimal places** (`toStringAsFixed(3)`).
4. **Language Rules:**
   - Code (classes, methods, variables, file names): **English only**.
   - UI labels, buttons, error messages, safety banners: **Natural Thai**.
   - Code comments: concise, only for non-obvious math/logic.
5. **Safety & Error Handling:**
   - Guard all edge cases: division by zero, `det == 0` (singular matrix), negative/zero denominators, invalid math syntax, empty inputs. Never throw unhandled exceptions to UI.
   - Electronics mode MUST display a prominent Thai safety warning banner stating values are theoretical (require safety factor, surge current, voltage rating, short-circuit protection, and battery swelling checks).
6. **Future OCR Hook:** Expose optional `VoidCallback? onScanNumber` on numeric input fields in `unit_cost` and `accounting` (unused until Phase 5).

## Architecture Rules
- Feature-first folders under `lib/features/<mode>/`.
- Keep pure math/finance/solver logic inside `lib/engines/` so it is unit-testable without Flutter widgets.
- Keep each file modular (aim under 500 lines; split widgets/controllers if larger).
- State preservation: Shell uses `IndexedStack` + responsive `NavigationDrawer` (width < 760px) / scrollable `NavigationRail` (width >= 760px).
- Never modify files belonging to unrequested phases unless required for shared wiring (`main.dart`, `app_db.dart`).

## Mandatory Definition of Done (Every Phase)
Before finishing any turn:
1. Run `flutter pub get` (if `pubspec.yaml` changed).
2. Run `flutter analyze` — fix ALL errors and warnings.
3. Run `flutter test` — all unit tests for implemented engines MUST pass.
4. Update `PROGRESS.md` to check off completed tasks/modes.
5. Report only: files changed, test results, and any blockers.
