; クリップボードの読み書きと消去。パスワードを残さないための仕組みはここにまとめる。

ClipSeq() => DllCall("GetClipboardSequenceNumber", "uint")

; 履歴（Win+V）、ほかの PC との同期、クリップボードを見張るソフトに渡さない印を付けて書く
SetClip(text) {
    loop 10 {
        if DllCall("OpenClipboard", "ptr", A_ScriptHwnd) {
            DllCall("EmptyClipboard")
            ok := PutClipData(13, text)
            for name in ["CanIncludeInClipboardHistory", "CanUploadToCloudClipboard", "ExcludeClipboardContentFromMonitorProcessing"]
                PutClipData(DllCall("RegisterClipboardFormat", "str", name, "uint"), 0)
            DllCall("CloseClipboard")
            if ok
                return
        }
        Sleep(30)
    }
    throw Error(Msg("clipBusy"))
}

PutClipData(fmt, value) {
    size := value is String ? StrPut(value, "UTF-16") : 4
    mem := DllCall("GlobalAlloc", "uint", 0x42, "uptr", size, "ptr"), p := DllCall("GlobalLock", "ptr", mem, "ptr")
    if value is String
        StrPut(value, p, "UTF-16")
    else
        NumPut("uint", value, p)
    DllCall("GlobalUnlock", "ptr", mem)
    if DllCall("SetClipboardData", "uint", fmt, "ptr", mem, "ptr")
        return true
    DllCall("GlobalFree", "ptr", mem)
    return false
}

; Chrome は、パスワードのコピーにだけ「履歴に残さない」印を付ける。中身を読まずに見分けるのに使う
ClipIsSecret() => DllCall("IsClipboardFormatAvailable", "uint", DllCall("RegisterClipboardFormat", "str", "CanIncludeInClipboardHistory", "uint")) != 0

EmptyClip() {
    loop 10 {
        if DllCall("OpenClipboard", "ptr", A_ScriptHwnd) {
            ok := DllCall("EmptyClipboard")
            DllCall("CloseClipboard")
            return ok != 0
        }
        Sleep(30)
    }
    return false
}

ScheduleClear(seq, ms) {
    S.clearSeq := seq
    Guard.Set(seq)
    SetTimer(ClearClipboard, -ms)
    Hotkey(Cfg.keepKey, "On")
}

; そのあと別のものがコピーされていたら、何もしない
ClearClipboard() {
    if S.clearSeq && ClipSeq() = S.clearSeq && !EmptyClip() {
        SetTimer(ClearClipboard, -500)
        return
    }
    Log("cleared")
    StopClear()
}

KeepClipboard() {
    StopClear()
    Tip(Msg("kept"), 2000)
}

StopClear() {
    S.clearSeq := 0
    Guard.Set(0)
    SetTimer(ClearClipboard, 0)
    Hotkey(Cfg.keepKey, "Off")
}

ClearNow() {
    ok := EmptyClip()
    if ok
        StopClear()
    Tip(ok ? Msg("clearedNow") : Msg("clipBusy"), 2000)
}

; 本体が異常終了しても消し残さないための見張り。消す予定がある間だけ、自分をもう1つ起動しておく。
; 渡すのはコピーの通し番号だけで、中身は渡さない
class Guard {
    static view := 0, pid := 0

    static Open(pid) {
        size := 4, name := "Local\GpmQuickAccess-" pid
        handle := DllCall("CreateFileMapping", "ptr", -1, "ptr", 0, "uint", 4, "uint", 0, "uint", size, "str", name, "ptr")
        this.view := DllCall("MapViewOfFile", "ptr", handle, "uint", 0xF001F, "uint", 0, "uint", 0, "uptr", size, "ptr")
        return this.view
    }

    static Set(seq) {
        if !this.view && !(seq && this.Open(ProcessExist()))
            return
        NumPut("uint", seq, this.view)
        this.Ensure()
        ; 前の見張りがちょうど終わるところだった場合に備えて、もう一度確かめる
        if seq
            SetTimer(() => this.Ensure(), -1000)
    }

    static Ensure() {
        if NumGet(this.view, "uint") && !(this.pid && ProcessExist(this.pid))
            try Run((A_IsCompiled ? '"' A_ScriptFullPath '"' : '"' A_AhkPath '" "' A_ScriptFullPath '"') " /guard " ProcessExist(), , , &pid), this.pid := pid
    }

    ; 見張りの側の処理
    static Watch(pid) {
        if !pid || !this.Open(pid)
            return
        while ProcessExist(pid) {
            if !NumGet(this.view, "uint")
                return
            Sleep(100)
        }
        seq := NumGet(this.view, "uint")
        while seq && ClipSeq() = seq && !EmptyClip()
            Sleep(200)
    }
}
