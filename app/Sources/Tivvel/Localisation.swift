import Foundation

enum Strings {
    static let english = ["settings":"Settings…", "done":"Done", "connect":"Connect to Claude Code", "connected":"Connected", "notYet":"Not yet", "awake":"Keep Mac awake with lid closed while Claude works", "permissions":"Set up permission…", "notifications":"Notifications when Claude asks something", "petSize":"Pet size", "sound":"Sound when Claude asks", "outfit":"Outfit", "launchLogin":"Launch at login", "language":"Language", "system":"System", "english":"English", "thai":"ไทย", "backup":"A backup is made and other hooks are kept. New Claude Code sessions pick this up; restart sessions already open.", "pmset":"Allows only pmset -a disablesleep 0/1.", "question":"Claude has a question", "hide":"Hide pet", "show":"Show pet", "quit":"Quit", "idle":"Resting", "thinking":"Thinking", "working":"Working", "input":"Waiting for your answer", "disconnect":"Disconnect from Claude Code…", "outfitAuto":"Auto", "outfitNone":"None", "sleepSetup":"Set up sleep permission…", "confirm":"Continue", "cancel":"Cancel"]
    static let thai = ["settings":"ตั้งค่า…", "done":"เสร็จแล้ว", "connect":"เชื่อมต่อ Claude Code", "connected":"เชื่อมต่อแล้ว", "notYet":"ยังไม่ได้ตั้งค่า", "awake":"กัน Mac หลับเมื่อพับจอขณะ Claude ทำงาน", "permissions":"ตั้งค่าสิทธิ์…", "notifications":"แจ้งเตือนเมื่อ Claude มีคำถาม", "petSize":"ขนาดน้อง", "sound":"เสียงเมื่อ Claude มีคำถาม", "outfit":"ชุด", "launchLogin":"เปิดเมื่อเข้าสู่ระบบ", "language":"ภาษา", "system":"ตามระบบ", "english":"English", "thai":"ไทย", "backup":"จะสำรอง settings.json และเก็บ hooks อื่นไว้ เซสชัน Claude Code ใหม่จะใช้ได้ทันที; เซสชันที่เปิดอยู่ต้องเริ่มใหม่", "pmset":"อนุญาตเฉพาะ pmset -a disablesleep 0/1", "question":"Claude มีคำถาม", "hide":"ซ่อนน้อง", "show":"แสดงน้อง", "quit":"ออก", "idle":"พักอยู่", "thinking":"กำลังคิด", "working":"กำลังทำงาน", "input":"รอคำตอบ", "disconnect":"ยกเลิกการเชื่อมต่อ Claude Code…", "outfitAuto":"อัตโนมัติ", "outfitNone":"ไม่ใส่", "sleepSetup":"ตั้งค่าสิทธิ์กันหลับ…", "confirm":"ดำเนินการ", "cancel":"ยกเลิก"]
    static func callAsFunction(_ key: String) -> String {
        let preference = UserDefaults.standard.string(forKey: "language") ?? "system"
        let thaiSelected = preference == "th" || (preference == "system" && (Locale.preferredLanguages.first ?? "").lowercased().hasPrefix("th"))
        return (thaiSelected ? thai : english)[key] ?? key
    }
}

func L(_ key: String) -> String { Strings.callAsFunction(key) }
