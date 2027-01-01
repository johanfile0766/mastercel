# OmniCalc Offline — Technical Specification (14 Modes)

## Global Shell & Shared Systems
- **App Name:** `omni_calc_offline`
- **Navigation:**
  - Width < 760px: `NavigationDrawer` grouped into 4 categories.
  - Width >= 760px: Scrollable `NavigationRail`.
  - Body: `IndexedStack` preserving state across all 14 tabs.
- **Global Memory (`M`):**
  - AppBar chip displaying stored value `M` (3 decimals, tap to copy).
  - Every mode supports `Send to M` and `Paste from M`.
- **Cross-Tab Graphing Link:**
  - Mode 10 (`equation_solver`) can pass an expression `f(x)` directly to Mode 4 (`graphing`) and switch tabs automatically.
- **Local Database (`lib/database/app_db.dart`):**
  - SQLite via `sqflite` on Android/iOS; automatic in-memory fallback on Web/Desktop without FFI.
  - Tables:
    1. `unit_cost_items` (`id, name, price, ship1, ship2, units, protein_per_unit, yield_percent, cost_per_unit, cost_per_100g_protein, created_at`)
    2. `calc_history` (`id, mode, expression, result, created_at`)
    3. `saved_presets` (`id, mode, title, payload_json, created_at`)

---

## 14 Modes Specification

### Group A: Core Calculators (5)
1. **`basic` — คิดเลขธรรมดา**
   - Expression evaluator, live preview, Undo/Backspace, scrollable History Tape (tap past result to insert), persisted in `calc_history`.
2. **`accounting` — เครื่องคิดเลขบัญชี**
   - Pure `Decimal` fixed-point engine (`lib/engines/accounting_engine.dart`).
   - Configurable decimal display (2–4 places, default 3).
   - Dedicated keys: `GT` (Grand Total accumulator), `MU` (Mark Up), `M+`, `M-`, `MRC`, `TAX+`, `TAX-` (editable rate, default 7%).
3. **`scientific` — เครื่องคิดเลขวิทยาศาสตร์**
   - Uses `math_expressions`.
   - Angle mode toggle: `DEG` / `RAD` / `GRAD`.
   - Functions: `sin/cos/tan`, `asin/acos/atan`, `log10`, `ln`, `sqrt`, `x^y`, `!`, `nCr`, `nPr`, constants (`π`, `e`), symbolic derivative `d/dx`.
4. **`graphing` — วาดกราฟสมการ 2D**
   - Interactive `CustomPainter` plotter (pinch-zoom, pan, reset viewport).
   - Multi-function overlay (up to 4 colored expressions), dynamic grid & axis labels, discontinuity/asymptote break detection, approximate X-intercept highlight.
   - Performance: compile expression ONCE on edit, never inside `paint()`.
5. **`matrix` — เมทริกซ์ (Matrix)**
   - Dynamic size selector `2x2` to `5x5` using `equations` (`RealMatrix`).
   - Operations: `A + B`, `A - B`, `A × B`, `det(A)`, `Aᵀ`, `trace(A)`, `A⁻¹`, LU Decomposition, Eigenvalues, and `Ax = b` solver.
   - Guard: block `A⁻¹` cleanly when `|det(A)| < 1e-12` (Singular Matrix).

### Group B: Finance & Value (4)
6. **`unit_cost` — เทียบราคาต่อหน่วย & โปรตีน 100g**
   - Multi-item comparison stored in SQLite, sorted cheapest-first (toggle sort by `บาท/โปรตีน 100g` or `บาท/หน่วย`).
   - Fields: `name`, `price`, `ship1`, `ship2` (import/2nd leg), `units`, `proteinPerUnit` (g, optional 0), `yieldPercent` (1–100%, default 100%).
   - Formulas (`Decimal`/3 decimals):
     - `totalCost = price + ship1 + ship2`
     - `costPerUnit = totalCost / units`
     - `realProtein = units * proteinPerUnit * (yieldPercent / 100)`
     - `costPer100gProtein = (totalCost / realProtein) * 100` (when `realProtein > 0`)
7. **`loan` — สินเชื่อ ดอกเบี้ย & โปะหนี้**
   - Flat Rate <-> Effective Rate (Newton-Raphson IRR) converter.
   - Monthly amortization schedule (payment, principal, interest, remaining balance).
   - Early payoff & extra monthly payment simulator showing exact interest saved and months reduced.
8. **`tax_margin` — VAT, หัก ณ ที่จ่าย & จุดคุ้มทุน**
   - Thai VAT 7% add/extract (`Decimal`).
   - Withholding Tax calculator (1%, 2%, 3%, 5%, custom).
   - Side-by-side Markup (`(Price - Cost) / Cost`) vs Margin (`(Price - Cost) / Price`).
   - Break-even selling price factoring platform fee %, payment fee %, fixed cost, and shipping.
9. **`trading_ev` — วิเคราะห์เทรด (EV, DCA & R:R)**
   - Multi-tranche DCA table: entry price + size -> weighted average entry + fee-adjusted break-even (maker/taker entry + exit fees).
   - Expected Value: `EV = (P_win * AvgWin) - ((1 - P_win) * AvgLoss)`.
   - Risk:Reward ratio, Position Sizing from account balance & max risk %, estimated Liquidation price (Long/Short + leverage).

### Group C: Engineering & Math (3)
10. **`equation_solver` — แก้สมการ แคลคูลัส & สถิติ**
    - Polynomial degree 1–4 (real & complex roots `a ± bi`, discriminant `Δ`, parabola vertex).
    - Linear systems `2x2` to `4x4` (Gaussian elimination with partial pivoting + singular guard).
    - Numerical root finder (`Brent` / `Newton`) for `f(x) = 0` on `[a, b]`.
    - Definite integral (`SimpsonRule`) on `[a, b]`.
    - Table statistics: Mean, Median, Population/Sample SD, Variance, Linear Regression (`y = mx + b`, `R²`).
    - Button: "เปิดในโหมดวาดกราฟ" linking expression to Mode 4.
11. **`electronics` — ไฟฟ้า & เมคคาทรอนิกส์**
    - Mandatory top Thai Safety Warning Banner.
    - Sub-calculators: Ohm's Law (`V/I/R/P`), Voltage Divider, Series/Parallel Resistors, RC Time Constant (`τ = R*C`, cutoff freq), Battery Runtime (`Wh`, `mAh`, `C-rate`, load A), Gear Ratio / Torque / Wheel Linear Speed (`v = ω * r`), basic DC wire gauge & fuse sizing (with safety factor).
12. **`programmer_unit` — โปรแกรมเมอร์ & แปลงหน่วย**
    - Real-time synced `BIN`, `OCT`, `DEC`, `HEX` inputs.
    - Bitwise ops: `AND`, `OR`, `XOR`, `NOT`, `<<`, `>>` + Two's Complement (8/16/32-bit).
    - SI & Engineering Unit Converter: Length, Mass, Torque (`N·m <-> kgf·cm`), Pressure, Temperature, Angle (`deg <-> rad`).
    - Linear Scaling / ADC Map: `out = (val - inMin) * (outMax - outMin) / (inMax - inMin) + outMin` (preset: `0..4095 -> 0..3.3V`).

### Group D: Daily Utilities (2)
13. **`split_bill` — แบ่งบิล & เคลียร์ยอดกองกลาง**
    - Add participants, add shared/individual items, optional VAT % + Service Charge % + Delivery fee.
    - Greedy minimum-transfer debt simplification algorithm ("ใครโอนให้ใครกี่บาท").
    - One-tap copy formatted Thai summary for chat.
14. **`date_trip` — วันที่ เวลา & ค่าน้ำมันทริป**
    - Date difference (days, weeks, months) and add/subtract N days (warranty/deadlines).
    - Fuel cost calculator: distance (km), consumption (km/L), fuel price (THB/L) -> THB/km, total fuel L, total trip cost + 2-vehicle comparison.

---

## Phase Breakdown
- **Phase 1:** Project setup, `app_db.dart`, 14-mode responsive `main.dart` + `M`, Mode 6 (`unit_cost`), Mode 10 (`equation_solver`), unit tests.
- **Phase 2:** Mode 1 (`basic`), Mode 2 (`accounting`), Mode 3 (`scientific`), Mode 5 (`matrix`), unit tests.
- **Phase 3:** Mode 4 (`graphing` + link from Mode 10), Mode 7 (`loan`), Mode 8 (`tax_margin`), Mode 9 (`trading_ev`), unit tests.
- **Phase 4:** Mode 11 (`electronics`), Mode 12 (`programmer_unit`), Mode 13 (`split_bill`), Mode 14 (`date_trip`), unit tests.
- **Phase 5:** SQLite JSON Export/Import backup, Light/Dark theme toggle, optional offline Number-Only OCR service (`lib/services/ocr_number_scanner.dart` using `google_mlkit_text_recognition`, regex `[0-9.,+-]`, tap-to-fill preview modal hooked into `unit_cost` & `accounting`).
