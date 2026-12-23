# Rune Circuit: Shardbound — 0.1.0

**เกม Action RPG ต้นฉบับสำหรับ Android และเดสก์ท็อป** สร้างใหม่ด้วย Godot/GDScript โดยใช้แนวระบบเกมแนว RPG เป็นแรงบันดาลใจ ไม่ได้ถอดหรือคัดลอกโค้ด ภาพ ตัวละคร UI แผนที่ เสียง หรือทรัพยากรเกมของผู้อื่น

เวอร์ชันนี้เป็น playable vertical slice แบบออฟไลน์ ไม่ใช่เกมเชิงพาณิชย์ที่สมบูรณ์ และไม่ใช่ซอร์สต้นฉบับของ Skill Master

## เริ่มต้น

- เปิด `project.godot` ด้วย Godot 4.8 (ตัวที่ใช้ทดสอบจริง) แล้วกด F6/F5 โดย F5 เริ่มจากฉากหลัก
- ไม่มี package dependencies, paid SDK, account, backend หรือ asset ภายนอก
- จอแนวนอน 1280×720 แบบ letterbox เมื่ออัตราส่วนจอต่างกัน

### คำสั่ง CLI

```sh
godot --headless --editor --path . --quit
godot --headless --path . --script res://tests/test_suite.gd
godot --path .
```

สำหรับผู้ใช้ Android อย่างเดียว: แตก ZIP แล้วนำไฟล์ทั้งหมดขึ้น GitHub (รวมโฟลเดอร์ซ่อน `.github`) ใช้ Actions workflow ชื่อ **Validate Godot source** สำหรับเช็กซอร์สและรัน tests ไม่ต้องติดตั้งเครื่องมือ build ในโทรศัพท์ เลือก **Build Android debug APK** เพื่อเริ่มงานบิวด์ APK แบบ manual เมื่อเตรียม repository แล้ว ทั้งสองเวิร์กโฟลว์ยังไม่ได้รันบน GitHub จริงจากการส่งมอบครั้งนี้

## วิธีเล่น

| การควบคุม | โทรศัพท์ | คีย์บอร์ด |
|---|---|---|
| เคลื่อนที่ | จอยซ้าย | WASD / ลูกศร |
| โจมตีปกติ | ปุ่ม Arc Strike / AUTO | 1 หรือ Space |
| สกิลพื้นที่ | Prism Pulse | 2 |
| หลบและฟัน | Rift Step | 3 |
| อัลติเมต | Starfall | 4 |
| อาวุธและอุปกรณ์ | Atelier | I |
| ภารกิจ | Contracts | J |
| เดินทาง | Atelier → Travel | M |
| กลับจากเมนู | Resume | Esc |

AUTO ON โจมตีเป้าหมายที่เข้าระยะด้วยอาวุธปัจจุบัน สกิลอื่นต้องกดเอง หลบวงเตือนสีแดงก่อนศัตรูโจมตี ใช้ทองสร้างอุปกรณ์และใช้ mastery shards เพิ่ม Rank ของสกิล เมื่อจบเวฟจะได้รางวัลและฟื้น HP บางส่วน บอสเกิดทุก 4 เวฟ

## ระบบที่มี

- สามอาวุธ: glaive, bow, scepter — ระยะโจมตี ความเร็ว และรูปแบบโจมตีต่างกัน
- สี่สกิลพร้อม cooldown, energy และ Rank สูงสุด 10
- สามพื้นที่ Lantern Grove, Copper Quarry และ Astral Vault ปลดล็อกตามระดับ
- ศัตรูสามชนิด + บอส Obsidian Herald พร้อมเตือนการโจมตี
- XP, Level 1–99, Gold, mastery shards, inventory ownership, การใส่อุปกรณ์ และภารกิจอัตโนมัติ
- เวฟเพิ่มความยากตามพื้นที่และระดับเวฟ
- minimap, HUD, touch joystick, ปุ่มสกิล, เมนู Atelier, การกลับมาเล่นหลังพ่ายแพ้
- เซฟความคืบหน้าใน JSON ภายในเครื่อง; เวฟที่ยังไม่จบจะเริ่มใหม่ (ไม่ใช่การเซฟตำแหน่งระหว่างการต่อสู้)
- ภาพ เกมเอฟเฟกต์ และไอคอนที่วาดด้วยคำสั่ง Godot เป็นงานต้นฉบับใน source ไม่ต้องใช้ไฟล์ภาพจากเกมบุคคลอื่น

## โครงสร้าง

```text
Rune-Circuit-Shardbound/
  project.godot
  scenes/main.tscn
  src/
    catalog.gd         # ข้อมูลอาวุธ/สกิล/ศัตรู/พื้นที่/ของ/ภารกิจ
    profile.gd         # XP, เศรษฐกิจ, inventory, mastery, local save
    combat_world.gd    # combat loop, wave AI, FX, procedural rendering
    main.gd            # UI/HUD, menu, input, autosave wiring
    touch_pad.gd       # joystick และการจัดการ touch ID
    minimap.gd         # radar
  tests/test_suite.gd  # ทดสอบตรรกะและฉากหลัก
  docs/
    REFERENCE_ANALYSIS.md
    ARCHITECTURE.md
    ANDROID.md
    VERIFICATION.md
  .github/workflows/validate.yml
  .github/workflows/android-debug.yml
  export_presets.cfg
```

## ข้อจำกัดที่ต้องพัฒนาต่อ

- ยังไม่มี APK ที่บิวด์หรือทดสอบบน Android จริง: ตัวโปรเจกต์ถูกทดสอบแบบ headless บน Linux
- กราฟิกแบบ procedural 2D; ยังไม่มี sprite animations, เพลง หรือเสียงประกอบภายนอก
- UI ภาษาอังกฤษ; เอกสารวิธีใช้ภาษาไทย
- ไม่ได้สร้าง multiplayer, PvP, raid ออนไลน์, เซิร์ฟเวอร์, บัญชีผู้ใช้, โฆษณา, IAP หรือระบบ cloud save
- ยังไม่ได้ตรวจภาพหน้าจอจากอุปกรณ์หรือยืนยันเฟรมเรตบนโทรศัพท์; ต้องทำ device QA ก่อนเผยแพร่
- เส้นทาง progression, economy, damage balance เป็นค่าตั้งต้นสำหรับปรับแก้ ไม่ใช่ค่าที่วัดจากเกมอ้างอิง

ดู `docs/ARCHITECTURE.md` สำหรับจุดขยายระบบ และ `docs/ANDROID.md` สำหรับการเตรียมส่งออกเกมเป็น APK
