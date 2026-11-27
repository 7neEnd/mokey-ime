#Requires AutoHotkey v2.0
#SingleInstance Force
#UseHook
SendMode "Input"

mokeyEnabled := true
morseBuffer := ""
configFile := A_ScriptDir "\mokey.txt"
letters := Map()
editorGui := ""
editorBox := ""

defaultCodes := [
    ".-=a", "-...=b", "-.-.=c", "-..=d", ".=e", "..-.=f",
    "--.=g", "....=h", "..=i", ".---=j", "-.-=k", ".-..=l",
    "--=m", "-.=n", "---=o", ".--.=p", "--.-=q", ".-.=r",
    "...=s", "-=t", "..-=u", "...-=v", ".--=w", "-..-=x",
    "-.--=y", "--..=z",
    "-----=0", ".----=1", "..---=2", "...--=3", "....-=4",
    ".....=5", "-....=6", "--...=7", "---..=8", "----.=9",
    ".-.-.-=.", "--..--=,", "..--..=?", ".----.='", "-..-.=/",
    "-.--.=(", "-.--.-=)", "---...=:", "-...-==", ".-.-.=+",
    "-....-=-", '.-..-.="', ".--.-.=@",
    "-.-.--=!", ".-...=&", "-.-.-.=;", "..--.-=_", "...-..-=$"
]

if !FileExist(configFile) {
    initial := ""
    for entry in defaultCodes
        initial .= entry "`n"
    FileAppend(initial, configFile, "UTF-8")
}
LoadMappings()

A_TrayMenu.Delete()
A_TrayMenu.Add("인코딩 편집", OpenEditor)
A_TrayMenu.Add("설정 다시 읽기", ReloadMappings)
A_TrayMenu.Add("켜기/끄기 (F8)", ToggleMokey)
A_TrayMenu.Add("입력 지우기 (F9)", ClearBuffer)
A_TrayMenu.Add()
A_TrayMenu.Add("종료", (*) => ExitApp())
A_IconTip := "Mokey - 켜짐"

F8::ToggleMokey()
F9::ClearBuffer()

#HotIf mokeyEnabled && !ModifiersHeld()
$sc034::AppendMorse(".")
$sc00C::AppendMorse("-")
$Enter::CommitMorse()
$Backspace::BackspaceMorse()
#HotIf

ModifiersHeld() {
    return GetKeyState("Ctrl", "P") || GetKeyState("Alt", "P")
        || GetKeyState("LWin", "P") || GetKeyState("RWin", "P")
}

LoadMappings() {
    global letters, configFile
    raw := FileRead(configFile, "UTF-8")
    parsed := Map()
    for line in StrSplit(raw, "`n", "`r") {
        line := Trim(line)
        if line = "" || SubStr(line, 1, 1) = ";"
            continue
        pos := InStr(line, "=")
        if !pos
            continue
        code := Trim(SubStr(line, 1, pos - 1))
        value := SubStr(line, pos + 1)
        if RegExMatch(code, "^[.-]+$") && value != ""
            parsed[code] := value
    }
    letters := parsed
}

ReloadMappings(*) {
    LoadMappings()
    ClearBuffer()
    TrayTip("Mokey", "설정을 다시 읽었습니다: " letters.Count "개", 1)
}

OpenEditor(*) {
    global editorGui, editorBox, configFile
    if IsObject(editorGui) {
        editorBox.Value := FileRead(configFile, "UTF-8")
        editorGui.Show()
        return
    }
    editorGui := Gui(, "Mokey - 인코딩 편집")
    editorGui.SetFont("s10", "Malgun Gothic")
    editorGui.AddText("w500", "한 줄에 모스부호=출력문자 형식으로 입력하세요. 예: .-=a")
    editorBox := editorGui.AddEdit("w500 r22 WantTab", FileRead(configFile, "UTF-8"))
    saveButton := editorGui.AddButton("Default w120", "저장 및 적용")
    saveButton.OnEvent("Click", SaveMappings)
    closeButton := editorGui.AddButton("x+10 w90", "닫기")
    closeButton.OnEvent("Click", (*) => editorGui.Hide())
    editorGui.OnEvent("Close", (*) => editorGui.Hide())
    editorGui.Show()
}

SaveMappings(*) {
    global editorGui, editorBox, configFile
    raw := StrReplace(editorBox.Value, "`r")
    count := 0
    for line in StrSplit(raw, "`n") {
        line := Trim(line)
        if line = "" || SubStr(line, 1, 1) = ";"
            continue
        pos := InStr(line, "=")
        if !pos || !RegExMatch(Trim(SubStr(line, 1, pos - 1)), "^[.-]+$") || SubStr(line, pos + 1) = "" {
            MsgBox("잘못된 줄: " line "`n형식: .-=a", "저장 실패", "Icon!")
            return
        }
        count += 1
    }
    if count = 0 {
        MsgBox("인코딩을 최소 하나 입력하세요.", "저장 실패", "Icon!")
        return
    }
    FileDelete(configFile)
    FileAppend(raw, configFile, "UTF-8")
    LoadMappings()
    ClearBuffer()
    editorGui.Hide()
    TrayTip("Mokey", count "개 인코딩을 적용했습니다.", 1)
}

AppendMorse(symbol) {
    global morseBuffer
    morseBuffer .= symbol
    ToolTip("Mokey: " morseBuffer)
}

CommitMorse() {
    global morseBuffer, letters
    if morseBuffer = "" {
        SendText(" ")
    } else if letters.Has(morseBuffer) {
        value := letters[morseBuffer]
        if GetKeyState("Shift", "P")
            value := StrUpper(value)
        SendText(value)
    } else {
        SoundBeep(650, 120)
        ToolTip("등록되지 않은 부호: " morseBuffer)
        SetTimer(() => ToolTip(), -1200)
    }
    morseBuffer := ""
    ToolTip()
}

BackspaceMorse() {
    global morseBuffer
    if StrLen(morseBuffer) > 0 {
        morseBuffer := SubStr(morseBuffer, 1, -1)
        if morseBuffer = ""
            ToolTip()
        else
            ToolTip("Mokey: " morseBuffer)
    } else {
        Send("{Backspace}")
    }
}

ToggleMokey(*) {
    global mokeyEnabled, morseBuffer
    mokeyEnabled := !mokeyEnabled
    morseBuffer := ""
    ToolTip()
    A_IconTip := mokeyEnabled ? "Mokey - 켜짐" : "Mokey - 꺼짐"
    TrayTip("Mokey", mokeyEnabled ? "켜짐" : "꺼짐", 1)
}

ClearBuffer(*) {
    global morseBuffer
    morseBuffer := ""
    ToolTip()
}
