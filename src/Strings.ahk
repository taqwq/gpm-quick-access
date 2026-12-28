; 画面に出す文。日本語と英語。{1} には呼び出し側が渡した値が入る。

Msg(key, values*) => Format(STRINGS[Language()][key], values*)

Language() {
    choice := IsSet(Cfg) ? Cfg.language : "auto"
    return choice = "ja" || choice = "en" ? choice : SubStr(A_Language, -2) = "11" ? "ja" : "en"
}

global STRINGS := Map("ja", Map(), "en", Map())
Say(key, ja, en) {
    STRINGS["ja"][key] := ja, STRINGS["en"][key] := en
}

; 呼び出し
Say("opening", "パスワードマネージャーを開いています", "Opening the password manager")
Say("searching", "ログイン情報を探しています", "Looking up your sign-in details")
Say("openFailed", "パスワードマネージャーを開けませんでした。{1}", "Could not open it. {1}")
Say("noWindow", "20秒待ってもウィンドウが表示されませんでした。Chrome のタブで開いた場合は、chrome://apps で Google パスワード マネージャーを右クリックし、「ウィンドウで開く」を選んでください。", "No window appeared within 20 seconds. If it opened as a Chrome tab, go to chrome://apps, right-click Google Password Manager and choose “Open in window”")
Say("notFront", "ほかのウィンドウの後ろに隠れている可能性があります。もう一度試してください。", "It is behind another window. Please try again")
Say("noSearch", "自動で検索できませんでした。サービス名を入力して検索してください。", "The search box was not found. Please search by hand")
Say("willPaste", "コピーすると、「{1}」に自動で貼り付けます。", "What you copy will be pasted into “{1}”")
Say("elevated", "「{1}」は管理者権限で実行されているため、自動では入力できません。コピーしてから Ctrl+V で貼り付けてください。", "“{1}” is running as administrator, so nothing can be typed into it. Copy, then paste with Ctrl+V")
Say("noAddress", "開いているページの URL を確認できないため、自動では入力しません。コピーしてから Ctrl+V で貼り付けてください。", "The page's address could not be read, so nothing will be pasted. Copy, then paste with Ctrl+V")
Say("unexpected", "エラーが発生しました。もう一度試してください。何度も発生する場合は、画面右下のアイコンを右クリックして「動作の確認」を開いてください。", "Something went wrong. Please try again. If it keeps happening, right-click the icon and choose “Check for problems”")

; GPM の画面で選んでもらう
Say("noRows", "「{1}」は見つかりませんでした。別のキーワードで検索して、使うサービスをクリックしてください。", "Nothing found for “{1}”. Search again and click the one to use")
Say("typeSearch", "サービス名で検索して、使うサービスをクリックしてください。", "Search for the service and click the one to use")
Say("chooseRow", "使うサービスをクリックしてください。", "Click the one to use")
Say("chooseAccount", "使うアカウントの番号を押してください。", "Press the number of the account to use")
Say("chooseOther", "ほかのサービスを探す", "Search for another service")
Say("chooseAccountClick", "使うアカウントで、ユーザー名のコピーボタンを押してください。", "Click “copy username” on the account to use")
Say("noUserName", "（ユーザー名なし）", "(no username)")
Say("partsMissing", "自動でコピーできませんでした。Chrome の更新で画面が変わった可能性があります。コピーボタンを押すと、自動で貼り付けます。", "The copy buttons were not found. A Chrome update may have changed the page. If you copy by hand, it will still be pasted")
Say("wrongSite", "開いているページ（{1}）が、パスワードを保存したサイト（{2}）と違うため、入力しませんでした。", "This page is {1}, but the account is saved for {2}. Nothing was filled in")
Say("siteUnknown", "パスワードを保存したサイトを確認できないため、自動では入力しません。コピーしてから Ctrl+V で貼り付けてください。", "The saved site could not be read from the page, so nothing will be pasted. Copy, then paste with Ctrl+V")
Say("remote", "「{1}」は別の PC の画面のため、自動では入力しません。コピーして Ctrl+V で貼り付けることはできますが、コピーした内容は接続先の PC にも送られます。", "“{1}” shows another computer, so nothing will be pasted. If you copy and press Ctrl+V, the other computer receives it too")
Say("pageChanged", "途中でページが変わったため、入力を中止しました。", "The page changed in the meantime, so nothing was filled in")

; 入力
Say("filled", "ID とパスワードを入力しました。ID を確認してからログインしてください。", "Username and password filled in. Check the username, then sign in")
Say("filledPassword", "パスワードを入力しました。", "Password filled in")
Say("idOnly", "ID を入力しました。パスワードの入力画面に進んだら、もう一度 {1} を押してください。", "Username filled in. When the password field appears, press {1} again")
Say("idOnlyUnsure", "ID を入力しました。パスワード欄が見つからないため、パスワードは入力していません。パスワード欄をクリックして、もう一度 {1} を押してください。", "Username filled in. The next field could not be confirmed as a password field, so it was left alone. Click the password field and press {1} again")
Say("notPassword", "パスワード欄が見つからないため、入力しませんでした。パスワード欄をクリックして、もう一度 {1} を押してください。", "This could not be confirmed as a password field, so nothing was filled in. Click the password field and press {1} again")
Say("idNotEmpty", "ID 欄にすでに文字が入っているため、入力しませんでした。ID 欄を空にして、もう一度 {1} を押してください。", "The username field already has text in it, so nothing was filled in. Clear it and press {1} again")
Say("idNotFocused", "ID 欄が見つからないため、入力しませんでした。ID 欄をクリックして、もう一度 {1} を押してください。", "The username field was not found, so nothing was filled in. Click it and press {1} again")
Say("noOrigin", "元のウィンドウに戻れなかったため、入力しませんでした。", "Could not return to the original window, so nothing was filled in")
Say("interrupted", "別のウィンドウに切り替わったため、入力を中止しました。", "Another window came to the front, so filling was stopped")
Say("fieldMoved", "途中でパスワード欄からカーソルが外れたため、入力しませんでした。パスワード欄をクリックして、もう一度 {1} を押してください。", "The password field is no longer selected, so nothing was filled in. Click it and press {1} again")
Say("touched", "途中でクリックやキー入力があったため、パスワードは入力していません。パスワード欄をクリックして、もう一度 {1} を押してください。", "You clicked or typed in the meantime, so the password was not filled in. Click the password field and press {1} again")
Say("copyFailed", "パスワードをコピーできなかったため、入力しませんでした。もう一度 {1} を押してください。", "The password could not be copied, so nothing was filled in. Press {1} again")
Say("learned", "次回から、{1} では「{2}」を自動で開きます。", "From now on, “{2}” opens by itself for {1}")

; コピー
Say("copied", "コピーしました。クリップボードは{1}秒後に消去します（消さない場合は {2} を押す）。", "Copied. It will be cleared in {1} seconds ({2} to keep)")
Say("pasted", "貼り付けました。クリップボードは{1}秒後に消去します（消さない場合は {2} を押す）。", "Pasted. The clipboard will be cleared in {1} seconds ({2} to keep)")
Say("plainField", "パスワード欄ではない可能性があるため、貼り付けませんでした。この欄に貼り付ける場合は Ctrl+V を押してください。コピーした内容は{1}秒後に消去します（消さない場合は {2} を押す）。", "This could not be confirmed as a password field, so nothing was pasted. Press Ctrl+V if you still want it there (cleared in {1} seconds, {2} to keep)")
Say("kept", "クリップボードの自動消去を中止しました。", "The clipboard will be kept")
Say("clearedNow", "クリップボードを消去しました。", "The clipboard was cleared")
Say("clipBusy", "ほかのアプリがクリップボードを使っています。少し待ってから、もう一度試してください。", "Another app is using the clipboard. Wait a moment and try again")

; 右下のアイコンのメニュー
Say("menuOpen", "パスワードマネージャーを開く`t{1}", "Open the password manager`t{1}")
Say("menuClear", "クリップボードを消去", "Clear the clipboard")
Say("menuAutoStart", "Windows の起動時に自動で起動する", "Start with Windows")
Say("menuSettings", "設定", "Settings")
Say("menuGuide", "使い方", "How to use")
Say("menuCheck", "動作の確認", "Check for problems")
Say("menuExit", "終了", "Exit")

; 使い方の窓
Say("guideTitle", "使い方", "How to use")
Say("guideSetup", "準備", "Setup")
Say("guideReady", "準備はできています。", "Ready to use.")
Say("guideNoChrome", "Google Chrome が見つかりません。Chrome をインストールしてから、もう一度この画面を開いてください。", "Google Chrome was not found. Install Chrome, then open this again.")
Say("guideNotReady", "最初に一度だけ、Google パスワード マネージャーを Chrome からインストールします。`n`n1.  下の URL を Chrome のアドレスバーに貼り付けて開く`n2.  「ショートカットを追加」をクリックする`n3.  確認画面で「インストール」をクリックする`n`nインストールが終わると、この表示は自動で切り替わります。", "Register the password manager as an app in Chrome. You only do this once.`n`n1.  Paste the address below into Chrome's address bar and open it`n2.  Choose Add shortcut`n3.  Choose Install in the window that appears`n`nThis message changes when it is done.")
Say("guideCopy", "URL をコピー", "Copy address")
Say("guideCopied", "コピーしました", "Copied")
Say("guideSteps", "1.  ログイン画面を開いて、{1} を押す`n2.  Windows Hello で本人確認をする（直前に済ませていれば表示されません）`n3.  入力された ID を確認して、ログインする`n`nID が入力されないときは、ID 欄をクリックしてから、もう一度 {1} を押してください。`n`n設定の変更や終了は、画面右下の赤いアイコンを右クリックして選びます。アイコンが見えないときは、「∧」をクリックしてください。", "1.  Open a sign-in screen and press {1}`n2.  Pass Windows Hello (skipped if you have just done it)`n3.  Check the username, then sign in`n`nIf the username is not filled in, click the username field and press the keys again.`n`nFor settings and exit, right-click the red icon at the bottom right of the screen. If you do not see it, look under “∧”.")
Say("guideHowTo", "ログインの手順", "Signing in")
Say("close", "閉じる", "Close")

; 設定の窓
Say("setTitle", "設定", "Settings")
Say("setHotkey", "ショートカットキー", "Shortcut")
Say("setChange", "変更", "Change")
Say("setPress", "キーを押してください", "Press new keys (Esc to cancel)")
Say("setFailed", "設定を保存できませんでした。{1} に書き込めるか確認してください。", "The settings could not be saved. Check that {1} can be written to.")
Say("setHotkeyBad", "{1} は使えません。ほかのアプリが使っている可能性があります。別のキーを選んでください。", "{1} cannot be used. Another app may be using it. Choose different keys.")
Say("setNeedModifier", "Ctrl、Alt、Shift、Windows キーのどれかと組み合わせてください。", "Combine it with Ctrl, Alt, Shift or the Windows key.")
Say("setFill", "ID とパスワードをまとめて入力する", "Fill in the username and password together")
Say("setHide", "パスワードマネージャーは、選ぶ必要があるときだけ表示する", "Show the password manager only when there is something to choose")
Say("setProbe", "パスワード欄かどうか判別できないアプリでも入力する（1文字入力して確認）", "Also fill in passwords in apps that do not reveal field types (types one character to check that the field is masked)")
Say("setClear", "クリップボードの自動消去", "Clear copies after")
Say("setSeconds", "秒後", "seconds")
Say("setProfile", "Chrome のプロファイル", "Chrome profile")
Say("setAutoStart", "Windows の起動時に自動で起動する", "Start with Windows")
Say("setLanguage", "表示言語", "Language")
Say("setLangAuto", "Windows の設定に合わせる", "Same as Windows")
Say("setServices", "アプリごとの検索ワード", "Search term for each app")
Say("setLearn", "選んだサービスを記憶し、次回から自動で開く", "Remember the service I choose and open it by itself next time")
Say("setApp", "アプリ", "App")
Say("setTerm", "検索ワード", "Search term")
Say("setAdd", "追加", "Add")
Say("setEdit", "編集", "Edit")
Say("setDelete", "削除", "Delete")
Say("setAskApp", "アプリの実行ファイル名（例: steam.exe）", "The app's file name (for example: steam.exe)")
Say("setAskTerm", "{1} の検索ワード", "Search term for {1}")
Say("save", "保存", "Save")
Say("cancel", "キャンセル", "Cancel")

; 動作の確認の窓
Say("checkTitle", "動作の確認", "Check for problems")
Say("checkRunning", "確認しています。途中でパスワードマネージャーが開きます。", "Checking. The password manager will open once.")
Say("checkNote", "この結果に ID やサービス名は含まれません。", "These results do not include any account or service names.")
Say("checkCopy", "結果をコピー", "Copy results")
Say("checkLog", "ログを保存する（パスワード、ID、サービス名は記録しません）", "Keep a log file (passwords, usernames and service names are never written)")
Say("checkLogOpen", "ログを開く", "Open log")
Say("checkOk", "正常", "OK")
Say("checkNg", "問題あり", "Problem")
Say("checkApp", "このアプリ", "This app")
Say("checkChrome", "Google Chrome", "Google Chrome")
Say("checkInstalled", "パスワードマネージャー", "Registered as an app")
Say("checkWindow", "ウィンドウの表示", "Finding the window")
Say("checkPage", "画面の読み取り", "Reading the page")
Say("checkSearch", "検索欄の操作", "Using the search box")
Say("checkNotRegistered", "「使い方」の「準備」を確認してください", "See Setup in “How to use”")
Say("checkNoInput", "文字を入力できません", "Could not enter text")
Say("checkMissing", "見つかりません", "Not found")
