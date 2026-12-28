; GPM の画面の検索欄を操作する。窓が後ろにあっても動く。

; 検索語を入れて、入力欄を返す。見つからなければ 0。ok には、値が入ったかどうかが入る
ApplySearch(gpm, term, &ok) {
    ok := false
    if !(box := OpenSearchBox(gpm))
        return 0
    ; 検索語がないときも、前に開いた項目の画面を残さない。仮の語を入れると GPM が一覧に戻る
    if term = "" && !OnListPage(gpm) {
        SetSearch(box, "----")
        loop 30 {
            if OnListPage(gpm)
                break
            Sleep(50)
        }
        box := OpenSearchBox(gpm) || box
    }
    ok := SetSearch(box, term)
    return box
}

; 一覧に並んでいる項目の「開く」ボタン
ListRows(gpm) => Uia.All(Uia.FromWindow(gpm), Uia.BY_ID, "seePasswordDetails")

; 項目の画面にあるアカウントの組。user は無いこともある（ユーザー名が空のとき）
FindCards(gpm) {
    cards := [], user := 0
    for el in Uia.All(Uia.FromWindow(gpm), Uia.BY_TYPE, Uia.BUTTON)
        switch Uia.AutomationId(el) {
            case "copyButton": user := el
            case "copyPasswordButton": cards.Push({user: user, password: el}), user := 0
            case "editButton", "deleteButton": user := 0
        }
    return cards
}

; 検索の入力欄を返す。窓の幅が狭いと虫めがねのボタンだけになっているので、押して入力欄を出す
OpenSearchBox(gpm) {
    deadline := A_TickCount + 6000, pressed := 0
    while A_TickCount < deadline {
        try {
            root := Uia.FromWindow(gpm)
            for el in Uia.All(root, Uia.BY_TYPE, Uia.EDIT)
                if Uia.ClassName(el) != "OmniboxViewViews" && Uia.Name(el) ~= "i)検索|search"
                    return el
            if DismissTimeout(gpm)
                continue
            if A_TickCount - pressed > 1000
                for name in ["パスワードを検索", "Search passwords"]
                    if button := Uia.First(root, Uia.BY_NAME, name) {
                        Uia.Invoke(button), pressed := A_TickCount
                        break
                    }
        }
        Sleep(50)
    }
    return 0
}

; 5分間操作しないと GPM は「タイムアウトしました」の小窓を出し、閉じるまで何も受け付けない。
; 小窓が出ている間は、ページの中のボタンが「理解しました」1つだけに見える
DismissTimeout(gpm) {
    try {
        page := Uia.First(Uia.FromWindow(gpm), Uia.BY_ID, "RootWebArea")
        buttons := page ? Uia.All(page, Uia.BY_TYPE, Uia.BUTTON) : []
        if buttons.Length = 1 && Uia.ClassName(buttons[1]) = "action-button" {
            Uia.Invoke(buttons[1]), Sleep(300)
            return true
        }
    }
    return false
}

SetSearch(box, text) {
    try {
        if Uia.GetValue(box) != text
            Uia.SetValue(box, text)
        ; Chrome は値を少し遅れて反映する
        loop 20 {
            if Uia.GetValue(box) = text
                return true
            Sleep(50)
        }
    }
    return false
}

; アプリの窓にも隠れたアドレス欄があり、いまの画面がわかる。項目を開いていると /passwords/ の後ろに続きが付く
OnListPage(gpm) {
    try return Uia.GetValue(Uia.First(Uia.FromWindow(gpm), Uia.BY_CLASS, "OmniboxViewViews")) ~= "password-manager/passwords/?(\?.*)?$"
    return true
}
