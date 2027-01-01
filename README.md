# OmniCalc Offline

แอปเครื่องคิดเลขออฟไลน์ 100% (14 โหมด) สำหรับ Android / Web / Windows พัฒนาด้วย Flutter & Dart (UI ภาษาไทย, Dark/Light Material 3)

## จุดเด่น
- **ออฟไลน์ 100%:** ไม่มีการเรียกเน็ต/HTTP ในทุกโหมด (รองรับ `sqflite` บนมือถือ และ in-memory fallback บน Web/Desktop)
- **ความแม่นยำทางการเงิน:** ใช้ Fixed-point `Decimal` สำหรับงานบัญชี ภาษี สินเชื่อ และต้นทุนต่อหน่วย (แสดงทศนิยม 3 ตำแหน่ง)
- **Global Memory (`M`) & Cross-Tab Link:** ส่งค่าระหว่างทุกโหมดได้ และส่งสมการจาก `equation_solver` ไปวาดกราฟ 2D ได้ทันที
- **การตั้งค่า (มุมขวาบน):** ธีม (มืด/สว่าง/ตามเครื่อง), สีหลัก 6 เฉด, ขนาดตัวอักษร, หน้าเริ่มต้น, จัดการ `M`, และ Backup/Restore JSON

## รายการ 14 โหมด
1. **คำนวณหลัก:** `basic`, `scientific` (Casio 991 & Modern Dark, `SHIFT`/`ALPHA`/`STO`, `sec`/`cosec`/`cot`, `a/b`, `x y/z`, `S⇔D`, `d/dx`), `graphing` (`CustomPainter` รองรับทั้ง `f(x)` และสมการโดยนัย `F(x,y)=0` เช่น `5y^2 - 3x^2 = 4`, แก้ไขสมการได้), `matrix` (ปรับขนาด `m×n` อิสระ 1..10)
2. **การเงินและความคุ้มค่า:** `unit_cost` (ต้นทุนต่อหน่วย & มูลค่า), `loan` (Flat↔Effective + กราฟเทียบไม่โปะ vs โปะเพิ่ม), `accounting` (`Decimal`, GT/MU/M+/M-/TAX), `tax_margin` (VAT 7%, WHT กำหนดเอง, Markup vs Margin, จุดคุ้มทุน), `trading_ev` (DCA, Break-even หลังค่าธรรมเนียม, EV, R:R, Liquidation)
3. **วิศวกรรมและคณิตศาสตร์:** `equation_solver` (พหุนามดีกรี 1–4, ระบบสมการ 2×2–4×4, Brent root, Simpson integral, สถิติ & Regression), `electronics` (พร้อมแบนเนอร์คำเตือนความปลอดภัย), `programmer_unit` (BIN/OCT/DEC/HEX, Bitwise, SI units, ADC Map)
4. **เครื่องมือประจำวัน:** `split_bill` (หารบิล + ลดรอบโอนเงิน + คัดลอกสรุปแชต), `date_trip` (นับวัน/บวกลบวัน + ค่าน้ำมันทริป)

## คำสั่งทดสอบและบิลด์
```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
flutter build apk --release
```
ไฟล์ Release APK จะอยู่ที่ `build/app/outputs/flutter-apk/app-release.apk`
