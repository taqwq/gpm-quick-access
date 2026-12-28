; Google パスワード マネージャー（GPM）をホットキーで呼び出し、ID とパスワードを元の窓に入れる常駐ツール。
; GPM がコピーしたパスワードは読まない。読むのは、画面に出ているユーザー名と、呼び出し元の欄の中身だけ。
#Requires AutoHotkey v2.0 64-bit
#SingleInstance Off
#Warn VarUnset, StdOut
#Warn Unreachable, StdOut
#NoTrayIcon
global APP_NAME := "GPM Quick Access"
global APP_VERSION := "0.9.2"
;@Ahk2Exe-Let Version = %A_PriorLine~U)^.+"(.+)".*$~$1%
;@Ahk2Exe-SetVersion %U_Version%
;@Ahk2Exe-SetName GPM Quick Access
;@Ahk2Exe-SetDescription GPM Quick Access
;@Ahk2Exe-SetCopyright Copyright (c) 2026 taqwq
;@Ahk2Exe-SetMainIcon build\icon.ico
#Include src\Uia.ahk
#Include src\Strings.ahk
#Include src\Config.ahk
#Include src\Log.ahk
#Include src\Clip.ahk
#Include src\Guess.ahk
#Include src\Gpm.ahk
#Include src\Fill.ahk
#Include src\View.ahk
#Include src\Ui.ahk

if A_Args.Length > 1 && A_Args[1] = "/guard" {
    DetectHiddenWindows(true)
    WinSetTitle("GpmQuickAccess guard", A_ScriptHwnd)
    Guard.Watch(Integer(A_Args[2]), A_Args.Length > 2 ? Integer(A_Args[3]) : 0)
    ExitApp()
}

; 入れ直すときや消すときに、インストーラーから呼ばれる
if A_Args.Length && A_Args[1] = "/exit" {
    CloseOthers()
    ExitApp()
}

Persistent()
SetTitleMatchMode(2)
SetKeyDelay(20, 20)

; 設定ファイルの場所を引数で渡せるのは、動作試験のときだけ
global Cfg := LoadConfig(A_Args.Length && EnvGet("GPMQA_TEST") = "1" ? A_Args[1] : ConfigPath())
; origin: 呼び出し元の窓 / site: 呼び出し元がブラウザーのときのページのドメイン
; armed: コピーされたら貼り付けるか / auto: ID とパスワードを続けて入れるか
; step: GPM の画面でどこまで進んだか（list → opening / choose → pick） / guesses: 検索する語の候補と、いま何番目か
; openedSite: 呼び出したときのページのドメイン / single: 1件だけ見つかり、確かめるために選んでもらっているか / pickWin: 番号を待っている GPM の窓 / away: ほかの窓に移った時刻
; card / item: 最後に選んだアカウントと、その項目の名前 / passwordFor: ID まで入れた窓 / clearSeq: 消す予定のコピーの通し番号
global S := {origin: 0, site: "", openedAt: 0, armed: false, auto: false, busy: false, delivering: false, deliveredAt: 0
    , step: "", stepAt: 0, count: -1, front: "", guesses: [], rank: 0, openedSite: "", searched: false, single: false, pickWin: 0, away: 0, cancel: false
    , card: 0, cards: [], item: "", passwordFor: 0, idAt: 0, clearSeq: 0, copySeq: 0, copyOnly: false}

OnError(Unexpected)
CloseOthers()
OnClipboardChange(ClipboardChanged)
OnExit(Leave)
View.Recover()
View.onEscape := CancelHidden
BuildTray()
if !RegisterHotkey()
    ShowSettings(Msg("setHotkeyBad", Cfg.hotkeyLabel))
else if !Cfg.exists
    ShowGuide()

Leave(*) {
    try View.Cancel()
    if S.clearSeq
        ClearClipboard()
    return 0
}

; 先に動いているものがあれば、終わってもらう（消す予定のコピーは、向こうが消してから終わる）
CloseOthers() {
    DetectHiddenWindows(true)
    for hwnd in WinGetList("ahk_class AutoHotkey")
        try if hwnd != A_ScriptHwnd && WinGetTitle(hwnd) ~= "i)^GpmQuickAccess main$|\\GpmQuickAccess\.(ahk|exe)( - AutoHotkey.*)?$" {
            pid := WinGetPID(hwnd)
            PostMessage(0x10, 0, 0, , hwnd)
            ProcessWaitClose(pid, 3)
        }
    ; 本体が消えると、見張りも消し終えてから終わる。入れ替えや削除の邪魔をしないよう、それも待つ
    for hwnd in WinGetList("GpmQuickAccess guard ahk_class AutoHotkey")
        try ProcessWaitClose(WinGetPID(hwnd), 3)
    WinSetTitle("GpmQuickAccess main", A_ScriptHwnd)
    DetectHiddenWindows(false)
}

; 想定外のエラーで、変数の中身（ID など）が AutoHotkey のエラーの窓に出ないようにする
Unexpected(e, mode) {
    Log("unexpected: " Type(e) " " e.What " " e.Line)
    try Tip(Msg("unexpected"), 8000)
    return 1
}

RegisterHotkey(key := Cfg.hotkey) {
    try {
        Hotkey(key, (*) => Toggle(), "On")
        return true
    }
    return false
}

; 設定の窓で保存したあと、その場で反映する
ApplyConfig() {
    path := Cfg.path, first := !Cfg.exists
    try Hotkey(Cfg.hotkey, "Off")
    if S.clearSeq
        ClearClipboard()
    global Cfg := LoadConfig(path)
    BuildTray()
    if !RegisterHotkey()
        ShowSettings(Msg("setHotkeyBad", Cfg.hotkeyLabel))
    else if first
        ShowGuide()
}

; ---------- 開く・隠す ----------

; 開いている途中だったら、開き終わったところでやめる
CancelHidden(*) {
    if S.busy || S.delivering
        S.cancel := true
    else
        Toggle()
}

Toggle() {
    if S.busy || S.delivering
        return
    S.busy := true
    try {
        active := WinExist("A")
        gpm := FindGpm()
        if gpm && active = gpm {
            StopAuto(), Strip.Hide(), S.armed := false
            HideGpm(gpm)
            Log("hide returned=" FocusOrigin())
        } else if gpm && S.passwordFor && S.card && A_TickCount - S.idAt < 120000 && SameApp(active, S.passwordFor) {
            ; ID まで入れたアプリでもう一度押したら、いまの画面にパスワードだけを入れる。
            ; 別のサイトに移っていたり、別の窓にパスワードの欄が無かったりしたら、はじめからの呼び出しとして扱う
            other := active != S.passwordFor, S.origin := active
            if !SameSiteNow(active) || !DeliverPassword(gpm, false, , other)
                OpenGpm(gpm, active)
        } else
            OpenGpm(gpm, active)
    } catch as e {
        Log("Toggle: " e.What " " e.Line)
        StopAuto(), S.armed := false
        try View.Cancel()
        Tip(Msg("openFailed", Reason(e)), 8000)
    } finally
        S.busy := false
}

; 続きを入れる前に、いまのページが保存されているサイトかを確かめ直す（画面が変わって、ドメインも変わることがある）
SameSiteNow(hwnd) {
    if !IsBrowserWindow(hwnd)
        return true
    S.site := HostOf(BrowserAddress(hwnd))
    return S.site != "" && OnSavedSite([S.card])
}

; 画面に出す理由。このツールが書いた文でないもの（Windows や AutoHotkey の英語のエラー）は出さない
Reason(e) => Type(e) = "Error" ? e.Message : Msg("unexpected")

; ID まで入れた窓の続きか。同じアプリの別の窓は、パスワードだけの画面に切り替わったときだけ続きとみなす
SameApp(a, b) {
    try return a = b || WinGetPID(a) = WinGetPID(b) && AppExe(a) = AppExe(b) && !IdField(a)
    return false
}

; タスクバーやデスクトップから呼ばれたときは、貼り付け先が無いものとして扱う
OriginWindow(hwnd) {
    try return WinGetClass(hwnd) ~= "^(Shell_.*TrayWnd|Progman|WorkerW|NotifyIconOverflowWindow|TopLevelWindowForOverflowXamlIsland|XamlExplorerHostIslandWindow)$"
        || WinGetPID(hwnd) = ProcessExist() ? 0 : hwnd
    return 0
}

OpenGpm(gpm, active) {
    active := OriginWindow(active)
    S.site := "", browser := active && IsBrowserWindow(active)
    if browser
        S.site := HostOf(BrowserAddress(active))
    blocked := !active ? "" : IsElevated(active) ? Msg("elevated", ShortTitle(active))
        : IsRemote(active) ? Msg("remote", ShortTitle(active)) : browser && S.site = "" ? Msg("noAddress") : ""
    guesses := active ? GuessTerms(active, Cfg.services) : []
    term := guesses.Length ? guesses[1].term : ""
    auto := active && blocked = "" && Cfg.autoFill && CanAutoFill(active)
    ; 呼び出すたびに、はじめの画面から探し直す。使う人が自分でコピーするアプリで続けて呼んだときだけは、
    ; 開いていた項目をそのまま見せる（ID → パスワードと続けてコピーするため）
    again := !auto && gpm && active && active = S.origin && A_TickCount - S.openedAt < Cfg.sessionMs
        && S.guesses.Length && term = S.guesses[1].term && S.site = S.openedSite
    if !gpm {
        if ChromeDir() = "" && Cfg.testLaunch = "" || !IsInstalled() {
            ShowGuide()
            return
        }
        gpm := OpenWindow()
    }
    StopAuto()
    S.origin := active, S.openedAt := A_TickCount, S.armed := active != 0 && blocked = "", S.away := 0
    ; 前の呼び出しで始まったコピーを、今回の窓に貼り付けない
    S.passwordFor := 0, S.card := 0, S.count := -1, S.copySeq := 0, S.openedSite := S.site
    S.guesses := guesses, S.rank := 1, S.searched := S.single := false
    ; 前に開いた項目が見えないよう、探し直すまで隠しておく
    S.cancel := false
    View.Conceal(gpm)
    if WinGetMinMax(gpm) = -1
        WinRestore(gpm)
    WinActivate(gpm)
    if !WinWaitActive(gpm, , 3)
        throw Error(Msg("notFront"))
    ; 時間切れなどで一覧に戻っていたら、続きの呼び出しでも検索し直す
    if auto && term != ""
        Tip(Msg("searching"), 10000, active)
    if DismissTimeout(gpm)
        Log("timeout dialog closed")
    found := again && S.item != "" && ItemName(gpm) = S.item || FillSearch(gpm, term)
    if S.cancel {
        Log("cancelled"), S.armed := false, Strip.Hide(), View.Cancel()
        return
    }
    S.auto := found && auto
    SetStep(found && term != "" ? "list" : "choose")
    Log("open guesses=" guesses.Length " again=" again " auto=" S.auto " blocked=" (blocked != ""))
    ; 探すものが決まっているときは、隠したまま進める
    if !S.auto || term = ""
        View.Show(gpm, active)
    if S.auto
        Fields.Wake(active)
    if S.armed
        SetTimer(AutoStep, 150)
    if !found
        Tip(blocked != "" ? blocked : Msg("noSearch"), 8000, gpm)
    else if blocked != ""
        Tip(blocked, 8000, gpm)
    else if S.auto && term = ""
        Tip(Msg("typeSearch"), 5000, gpm)
    else if S.armed && !S.auto
        Tip(Msg("willPaste", ShortTitle(active)), 5000, gpm)
}

IsBrowserWindow(hwnd) {
    try return IsBrowser(WinGetProcessName(hwnd))
    return false
}

OpenWindow() {
    LaunchGpm()
    deadline := A_TickCount + 20000, told := false
    while !(gpm := FindGpm()) {
        if A_TickCount > deadline
            throw Error(Msg("noWindow"))
        if !told && A_TickCount > deadline - 19000
            told := true, Tip(Msg("opening"), 19000)
        Sleep(50)
    }
    Strip.Hide()
    return gpm
}

FillSearch(gpm, term) {
    if !(box := ApplySearch(gpm, term, &ok)) {
        Log("search box not found")
        return false
    }
    try Uia.Focus(box)
    if !WinActive(gpm)
        return true
    if !ok {
        Log("SetValue failed; typing instead")
        Send("^a"), SendText(term)
    }
    ; 推定が外れていたら、そのまま打ち直せるように全選択しておく
    if term != ""
        Send("^a")
    return true
}

; ---------- GPM の画面を見ながら進める ----------

SetStep(step) {
    S.step := step, S.stepAt := A_TickCount, S.count := -1
}

StopAuto() {
    S.auto := false
    SetTimer(AutoStep, 0)
    PickKeys(false)
}

; 候補が1つに決まるときは代わりに開き、選ぶ必要があるときは、使う人が選ぶのを待つ
AutoStep() {
    if S.busy || S.delivering
        return
    gpm := FindGpm()
    if !S.armed || !gpm || A_TickCount - S.openedAt > Cfg.sessionMs {
        StopAuto(), S.armed := false
        try View.Cancel()
        return
    }
    if !WinActive(gpm) {
        ; Windows Hello の窓が出ている間などは待つ
        try front := WinGetProcessName("A")
        catch
            front := "?"
        if front != S.front
            Log("waiting: front=" (front = "CredentialUIBroker.exe" ? front : "other"))
        S.front := front, S.stepAt := A_TickCount
        if !Abandoned()
            S.away := front = "CredentialUIBroker.exe" ? 0 : S.away || A_TickCount
        return
    }
    if Abandoned()
        return
    S.front := "", S.away := 0
    ; まとめて入れないときは、使う人がコピーするのを待つ
    if !S.auto
        return
    ; 思ったとおりに進まないときは、見えないまま待たせず、使う人に任せる
    if View.on && S.step != "pick" && A_TickCount - S.stepAt > 7000 {
        SetStep("choose"), AskToChoose(gpm, Msg("chooseRow"))
        return
    }
    try {
        if OnListPage(gpm)
            OnList(gpm)
        else
            OnItem(gpm)
    } catch as e
        Log("AutoStep: " e.What " " e.Line)
}

; ほかの窓に移ったままだったら、やめたものとみなす。あとで別の用で GPM を開いたときに、元の窓へ入れないため。
; 見る間隔が空いても見落とさないよう、GPM に戻ったときと、入れる前にも確かめる
Abandoned() {
    if !S.away || A_TickCount - S.away < 5000
        return false
    Log("left"), StopAuto(), S.armed := false, S.away := 0
    ; 使う人が自分で GPM に戻ってきたのなら、見せる
    try if View.on && WinActive(View.on)
        View.Show(View.on)
    else
        View.Cancel()
    return true
}

; GPM の画面を見せて、使う人に選んでもらう
AskToChoose(gpm, text, ms := 8000) {
    View.Show(gpm, S.origin)
    Tip(text, ms, gpm)
}

; 表示が落ち着くまで待つ（2回続けて同じ数なら true）
Settled(count) {
    if count = S.count
        return true
    S.count := count
    return false
}

OnList(gpm) {
    switch S.step {
        case "pick", "item": PickKeys(false), SetStep("choose"), View.Show(gpm, S.origin)
        case "opening":
            ; Windows Hello をやめたときなどは、選び直してもらう
            if A_TickCount - S.stepAt > 2500
                SetStep("choose"), AskToChoose(gpm, Msg("chooseRow"))
        case "choose":
            ; 使う人が打ち直したかを見ておく（選んだ項目を、このアプリの語として覚えるため）
            if (typed := SearchText(gpm)) != "" && typed != (S.guesses.Length ? S.guesses[S.rank].term : "")
                S.searched := true
        case "list":
            guess := S.guesses[S.rank]
            if SearchText(gpm) != guess.term {
                ; 隠している間に文字が打たれたときも、ここに来る。見えないところに打たせ続けない
                S.searched := true, SetStep("choose"), View.Show(gpm, S.origin)
                return
            }
            rows := ListRows(gpm)
            if !Settled(rows.Length)
                return
            Log("rows=" rows.Length " guess=" S.rank)
            if !rows.Length && S.rank < S.guesses.Length {
                ; 実行ファイル名で見つからなければ、会社名と製品名で探す
                S.rank += 1
                FillSearch(gpm, S.guesses[S.rank].term), SetStep("list")
            } else if row := PickRow(rows, guess)
                SetStep("opening"), Uia.Invoke(row.open)
            else {
                if !rows.Length && S.rank > 1
                    S.rank := 1, FillSearch(gpm, S.guesses[1].term)
                SetStep("choose"), S.single := rows.Length = 1
                AskToChoose(gpm, rows.Length ? Msg("chooseRow") : Msg("noRows", S.guesses[1].term))
            }
    }
}

OnItem(gpm) {
    if S.step = "pick"
        return
    if S.step = "list" || S.step = "choose"
        SetStep("item")
    cards := FindCards(gpm)
    if !Settled(cards.Length)
        return
    if !cards.Length {
        if A_TickCount - S.stepAt > 5000 {
            Log("no copy buttons"), S.auto := false, S.armed := S.site = ""
            AskToChoose(gpm, Msg(S.site = "" ? "partsMissing" : "siteUnknown"), 10000)
        }
        return
    }
    Log("cards=" cards.Length)
    if S.site != "" && !OnSavedSite(cards) {
        S.armed := false, StopAuto()
        AskToChoose(gpm, Msg("wrongSite", S.site, SiteList(cards)), 10000)
        return
    }
    S.cards := cards
    if cards.Length = 1 {
        Deliver(gpm, cards[1])
        return
    }
    SetStep("pick")
    if cards.Length > 9 {
        AskToChoose(gpm, Msg("chooseAccountClick"), 60000)
        return
    }
    text := Msg("chooseAccount")
    for i, card in cards
        text .= "`n" i "`t" (card.id = "" ? Msg("noUserName") : card.id)
    text .= "`n0`t" Msg("chooseOther") "`nEsc`t" Msg("cancel")
    S.pickWin := gpm, PickKeys(cards.Length)
    Tip(text, Cfg.sessionMs, View.on ? S.origin : gpm)
}

SiteList(cards) => cards.Length && cards[1].sites.Length ? cards[1].sites[1] : "?"

OnSavedSite(cards) {
    for card in cards
        for site in card.sites
            if SameSite(S.site, site)
                return true
    return false
}

; アカウントを選んでもらう間だけ、GPM の窓で 1 から count までのキーを使えるようにする
PickKeys(count) {
    static active := 0
    on := count > 0
    if count = active
        return
    HotIf(PickingAccount)
    loop on ? count : active {
        Hotkey(A_Index, PickNumber, on ? "On" : "Off")
        Hotkey("Numpad" A_Index, PickNumber, on ? "On" : "Off")
    }
    for key in ["0", "Numpad0", "Escape"]
        Hotkey(key, PickNumber, on ? "On" : "Off")
    HotIf()
    active := count
    if !on && !S.delivering
        Strip.Hide()
}

; キーを押すたびに Windows から呼ばれるので、すぐに答えられることだけを見る
PickingAccount(*) => S.step = "pick" && S.auto && WinActive(S.pickWin)

PickNumber(key) {
    ; 検索欄などに数字を打っているときは、選んだことにせず、そのまま打たせる
    try if !View.on && Uia.Type(el := Uia.Focused()) = Uia.EDIT && !Uia.Flag(el, Uia.IS_READONLY) {
        Send("{" key "}")
        return
    }
    if key = "Escape"
        Toggle()
    else if SubStr(key, -1) = "0"
        PickOther()
    else
        PickCard(Integer(SubStr(key, -1)))
}

; 開いた項目が目当てのサービスでなかったとき。一覧に戻して、選び直してもらう
PickOther() {
    if S.busy || S.delivering || !(gpm := FindGpm())
        return
    S.busy := true
    try {
        PickKeys(false), FillSearch(gpm, S.guesses.Length ? S.guesses[S.rank].term : "")
        SetStep("choose"), S.searched := true, AskToChoose(gpm, Msg("typeSearch"))
    } finally
        S.busy := false
}

PickCard(n) {
    if n <= S.cards.Length && (gpm := FindGpm()) && !S.busy && !S.delivering && !Abandoned()
        Deliver(gpm, S.cards[n])
}

; 押されたコピーのボタンが、どのアカウントのものかを調べる。わからなければ 0
CopiedCard(cards) {
    for card in cards
        for button in [card.user, card.password]
            try if button && Uia.Flag(button, Uia.HAS_FOCUS)
                return card
    return 0
}

; 手でコピーしたものを、表示中のページに貼り付けてはいけない理由。よければ ""
SiteProblem(gpm) {
    if S.site = ""
        return ""
    cards := []
    try cards := FindCards(gpm)
    if !cards.Length
        return Msg("siteUnknown")
    ; どのアカウントのコピーかわからないときは、全部が同じサイトのものであることを確かめる
    for card in (copied := CopiedCard(cards)) ? [copied] : cards
        if !OnSavedSite([card])
            return Msg("wrongSite", S.site, SiteList([card]))
    return ""
}

; ---------- 元の窓に入れる ----------

Deliver(gpm, card) {
    if S.site != "" && !OnSavedSite([card]) {
        S.armed := false, StopAuto()
        AskToChoose(gpm, Msg("wrongSite", S.site, SiteList([card])), 10000)
        return
    }
    S.delivering := true, S.armed := false, S.card := card
    S.item := item := ItemName(gpm)
    StopAuto(), Strip.Hide()
    problem := "", hadId := card.id != "", before := ClipSeq(), next := false, learned := ""
    try {
        View.PutAway(gpm)
        ReturnToOrigin()
        if hadId
            problem := PutId(S.origin, card.id)
        Log("id ok=" (problem = "" || problem = "skip"))
        if problem = "skip"
            hadId := false
        else if problem != "" {
            Tip(problem, 9000)
            return
        }
        S.passwordFor := S.origin, S.idAt := A_TickCount, next := true
    } catch as e {
        Log("Deliver: " e.What " " e.Line)
        Tip(Reason(e), 7000)
        return
    } finally {
        ; 続けてパスワードに進むときは、間にほかの操作を割り込ませない
        S.delivering := next, S.deliveredAt := A_TickCount
        ClearSoon(before)
    }
    try learned := Learn(item)
    DeliverPassword(gpm, hadId, learned)
}

; 自分が書き換えたときだけ、消す予定に入れる（使う人がコピーしていたものを消さないため）
ClearSoon(before) => ClipSeq() != before ? ScheduleClear(ClipSeq(), Cfg.clearMs) : 0

; 元の窓を前面に戻す。ページが変わっていたら止める
ReturnToOrigin() {
    if !FocusOrigin()
        throw Error(Msg("noOrigin"))
    WaitKeysUp()
    Sleep(Cfg.pasteDelay)
    if S.site != "" && HostOf(BrowserAddress(S.origin)) != S.site
        throw Error(Msg("pageChanged"))
}

; 続きの呼び出しでなかったとき（retry で、パスワードの欄が無い）だけ false
DeliverPassword(gpm, tab, note := "", retry := false) {
    S.delivering := true, before := ClipSeq(), checked := false
    try {
        if !WinActive(S.origin)
            ReturnToOrigin()
        WaitKeysUp()
        how := GoToPassword(S.origin, tab)
        Log("password field=" how)
        if how = "" {
            ; 案内のとおりにもう一度押せば、続きから入れられるようにしておく
            S.passwordFor := S.origin, S.idAt := A_TickCount
            if retry
                return false
            Tip(Msg(!tab ? "notPassword" : ShowsFields(S.origin) ? "idOnly" : "idOnlyUnsure", Cfg.hotkeyLabel), 9000)
            return true
        }
        ClearSoon(before), checked := true
        Hands.Watch(S.origin)
        CopyPassword(gpm)
        ReturnToOrigin()
        ; 待つ間に別のものがコピーされていたら、それは貼り付けない
        if !CopiedByGpm(gpm)
            throw Error(Msg("copyFailed", Cfg.hotkeyLabel))
        PastePassword(S.origin, how)
        ScheduleClear(ClipSeq(), Cfg.clearMs)
        S.passwordFor := 0
        Log("password sent")
        Tip(Msg(tab ? "filled" : "filledPassword") (note = "" ? "" : "`n" note), 5000)
    } catch as e {
        Log("DeliverPassword: " e.What " " e.Line)
        ; もう一度押せば、パスワードだけを入れ直せるようにしておく
        S.passwordFor := S.origin, S.idAt := A_TickCount
        ; 入れなかったパスワードは、すぐに消す
        if S.clearSeq
            ClearClipboard()
        Tip(Reason(e), 9000, S.origin)
    } finally {
        Hands.Stop()
        ; Windows Hello をキャンセルしたときなどに、見えない窓を前面に残さない
        try View.Cancel()
        S.delivering := false, S.deliveredAt := A_TickCount
        if !checked
            ClearSoon(before)
        if Cfg.afterCopy = "close" && !S.passwordFor && WinExist(gpm)
            WinClose(gpm)
    }
    return true
}

; まず GPM を後ろに置いたまま押す。だめなら前面に出して押す（Windows Hello が出たら、通すのを待つ）
CopyPassword(gpm) {
    seq := ClipSeq(), S.cancel := false
    ; 時間切れの小窓が出ていたら、開いていた項目はもう無い
    if DismissTimeout(gpm) {
        S.card := 0
        throw Error(Msg("copyFailed", Cfg.hotkeyLabel))
    }
    try Uia.Invoke(S.card.password)
    if !WaitCopy(gpm, seq, 1200) {
        Log("copy needs front")
        try {
            View.Conceal(gpm)
            if WinGetMinMax(gpm) = -1
                WinRestore(gpm)
            WinActivate(gpm), WinWaitActive(gpm, , 2)
            ; 前に出す間に、はじめの分が届いていれば、もう押さない
            if !(copied := WaitCopy(gpm, seq, 200))
                Uia.Invoke(S.card.password)
        } catch {
            ; 窓が閉じたか、画面が変わってボタンが無くなった。次は、はじめからやり直す
            S.card := 0
            throw Error(Msg("copyFailed", Cfg.hotkeyLabel))
        }
        if !copied && !WaitCopy(gpm, seq, 15000)
            throw Error(Msg("copyFailed", Cfg.hotkeyLabel))
        Sleep(100)
    }
    View.PutAway(gpm)
}

; GPM の Chrome がクリップボードに書くのを待つ。書かれたら、すぐに消す予定へ入れる。
; Windows Hello が出ている間は待ち続け、閉じてから 2 秒たっても書かれなければ、やめたものとみなす
WaitCopy(gpm, seq, ms) {
    deadline := A_TickCount + ms, limit := A_TickCount + 120000
    while A_TickCount < Min(deadline, limit) {
        if HelloShown()
            deadline := A_TickCount + 2000
        if S.cancel || !WinExist(gpm)
            return false
        if ClipSeq() != seq && CopiedByGpm(gpm) && !(OtherChrome(gpm) && !ClipIsSecret()) {
            ; Chrome は中身と印を順に書くので、書き終わるのを待つ。途中の番号を覚えると、消せなくなる
            loop {
                now := ClipSeq()
                Sleep(50)
            } until now = ClipSeq() && DllCall("IsClipboardFormatAvailable", "uint", 13) || A_Index > 20
            ScheduleClear(ClipSeq(), Cfg.clearMs)
            return true
        }
        Sleep(30)
    }
    return false
}

; 前にあるのが、GPM と同じ Chrome の別の窓か
OtherChrome(gpm) {
    active := WinExist("A")
    try return active && active != gpm && WinGetPID(active) = WinGetPID(gpm)
    return false
}

HelloShown() {
    try return WinGetProcessName("A") = "CredentialUIBroker.exe"
    return false
}

CopiedByGpm(gpm) {
    DllCall("GetWindowThreadProcessId", "ptr", DllCall("GetClipboardOwner", "ptr"), "uint*", &pid := 0)
    try return pid && pid = WinGetPID(gpm)
    return false
}

WaitKeysUp() {
    for key in ["Ctrl", "Shift", "Alt", "LWin", "RWin", "LButton", "Enter", "Space"]
        KeyWait(key, "T2")
}

FocusOrigin() {
    if !S.origin || !WinExist(S.origin)
        return false
    if WinGetMinMax(S.origin) = -1
        WinRestore(S.origin)
    WinActivate(S.origin)
    return WinWaitActive(S.origin, , 2) != 0
}

; 使う人が検索し直して選んだとき、または1件だけ見つかったものを選んだとき、その項目をアプリの語として覚える。
; ID が入ったあとにだけ呼ぶ。候補が複数あって選んだだけのときは覚えない（毎回選べるようにするため）
Learn(item) {
    if !Cfg.learn || item = "" || S.site != "" || !(S.searched || S.single)
        return ""
    exe := StrLower(AppExe(S.origin))
    if exe = "" || IsBrowser(exe) || IsHost(exe) || Cfg.services.Get(exe, "") = item
        return ""
    try SaveSetting(Cfg.path, "Services", exe, item)
    catch
        return ""
    Cfg.services[exe] := item
    Log("learned")
    return Msg("learned", exe, item)
}

; ---------- 使う人が自分でコピーしたとき ----------

ClipboardChanged(type) {
    ; すぐに離されても取りこぼさないよう、Shift は先に見ておく
    shift := ShiftDown()
    if type = 0 || !DllCall("IsClipboardFormatAvailable", "uint", 13) || S.delivering
        return
    if !(gpm := FindGpm()) || !CopiedByGpm(gpm)
        return
    seq := ClipSeq(), secret := ClipIsSecret()
    ; 自分で入れた直後に遅れて届いたコピーは、消すだけにする
    if !S.armed && A_TickCount - S.deliveredAt < 3000 {
        if S.clearSeq || secret
            ScheduleClear(seq, Cfg.clearMs)
        return
    }
    ; 同じ Chrome の、別の窓でのコピーは対象にしない
    other := OtherChrome(gpm), open := false
    try open := WinGetMinMax(gpm) != -1 && A_TickCount - S.openedAt < Cfg.sessionMs
    ; パスワードは、GPM の窓がすぐに閉じられたり後ろに回ったりしても消す
    if secret && (!other || open)
        ScheduleClear(seq, Cfg.clearMs)
    if other
        return
    S.copySeq := seq, S.copyOnly := shift
    Log("copy seen")
    SetTimer(HandleCopy, -30)
}

ShiftDown() => DllCall("GetAsyncKeyState", "int", 0x10, "short") < 0

HandleCopy() {
    ; ほかの動きの途中なら、終わってから見る
    if S.busy || S.delivering {
        SetTimer(HandleCopy, -200)
        return
    }
    S.busy := true
    try PasteCopied(S.copySeq)
    catch as e {
        Log("HandleCopy: " e.What " " e.Line)
        Tip(Reason(e), 7000)
    } finally
        S.busy := false
}

PasteCopied(seq) {
    if !(gpm := FindGpm()) || ClipSeq() != seq
        return
    sec := Round(Cfg.clearMs / 1000)
    ; Windows Hello の窓が閉じて GPM に戻るまで少し待つ
    if !WinWaitActive(gpm, , 1.5) || ClipSeq() != seq {
        if S.clearSeq = seq
            Tip(Msg("copied", sec, Cfg.keepLabel), 4000)
        return
    }
    secret := ClipIsSecret()
    try secret := secret || Uia.AutomationId(Uia.Focused()) = "copyPasswordButton"
    Log("copy detected armed=" S.armed " masked=" secret)
    ScheduleClear(seq, Cfg.clearMs)
    if S.copyOnly || ShiftDown() || Abandoned() || !S.armed || A_TickCount - S.openedAt > Cfg.sessionMs || !WinExist(S.origin) {
        Tip(Msg("copied", sec, Cfg.keepLabel), 4000)
        return
    }
    if S.auto && !secret && (card := CopiedCard(FindCards(gpm))) {
        if card.id = ""
            card.id := A_Clipboard
        Deliver(gpm, card)
        return
    }
    StopAuto(), S.armed := false
    if (problem := SiteProblem(gpm)) != "" {
        S.item := ""
        AskToChoose(gpm, problem, 10000)
        return
    }
    S.openedAt := A_TickCount, S.item := ItemName(gpm)
    HideGpm(gpm)
    ReturnToOrigin()
    if ClipSeq() != seq
        return
    if secret && !TakesPassword(S.origin) {
        Log("not a password field")
        Tip(Msg("plainField", sec, Cfg.keepLabel), 8000)
        return
    }
    if !WinActive(S.origin)
        throw Error(Msg("interrupted"))
    SendInput("^v")
    Log("pasted")
    Tip(Msg("pasted", sec, Cfg.keepLabel), 5000)
}
