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
Say("openFailed", "開けませんでした。{1}", "Could not open it. {1}")
Say("noWindow", "20 秒待っても窓が出ませんでした。Chrome のタブで開いたときは、chrome://apps で Google パスワード マネージャーを右クリックし、「ウィンドウで開く」を選んでください", "No window appeared within 20 seconds. If it opened as a Chrome tab, go to chrome://apps, right-click Google Password Manager and choose “Open in window”")
Say("notFront", "パスワードマネージャーを前面に出せませんでした", "Could not bring the password manager to the front")
Say("noSearch", "検索欄が見つかりません。手で検索してください", "The search box was not found. Please search by hand")
Say("willPaste", "コピーすると「{1}」に貼り付けます", "What you copy will be pasted into “{1}”")
Say("elevated", "「{1}」は管理者として動いているため、入力できません。コピーして Ctrl+V で貼り付けてください", "“{1}” is running as administrator, so nothing can be typed into it. Copy, then paste with Ctrl+V")
Say("noAddress", "ページのアドレスを読めないので、貼り付けません。コピーして Ctrl+V で貼り付けてください", "The page's address could not be read, so nothing will be pasted. Copy, then paste with Ctrl+V")
Say("unexpected", "うまく動きませんでした。もう一度試してください。続くときは、右下のアイコンを右クリックして「動作の確認」を選んでください", "Something went wrong. Please try again. If it keeps happening, right-click the icon and choose “Check for problems”")

; GPM の画面で選んでもらう
Say("noRows", "「{1}」は見つかりません。検索し直して、使うものをクリックしてください", "Nothing found for “{1}”. Search again and click the one to use")
Say("typeSearch", "サービス名で検索して、使うものをクリックしてください", "Search for the service and click the one to use")
Say("chooseRow", "使うものをクリックしてください", "Click the one to use")
Say("chooseAccount", "使うアカウントの番号を押してください", "Press the number of the account to use")
Say("chooseAccountClick", "使うアカウントの、ユーザー名のコピーを押してください", "Click “copy username” on the account to use")
Say("noUserName", "（ユーザー名なし）", "(no username)")
Say("partsMissing", "コピーのボタンが見つかりません。Chrome の更新で画面が変わった可能性があります。手でコピーすれば、貼り付けまではできます", "The copy buttons were not found. A Chrome update may have changed the page. If you copy by hand, it will still be pasted")
Say("wrongSite", "表示中のページは {1} です。保存されているサイト（{2}）と違うため、入れていません", "This page is {1}, but the account is saved for {2}. Nothing was filled in")
Say("siteUnknown", "保存されているサイトを画面から読めないので、貼り付けません。コピーして Ctrl+V で貼り付けてください", "The saved site could not be read from the page, so nothing will be pasted. Copy, then paste with Ctrl+V")
Say("remote", "「{1}」は別の PC の画面なので、貼り付けません。コピーして Ctrl+V で貼り付けると、相手の PC にも渡ります", "“{1}” shows another computer, so nothing will be pasted. If you copy and press Ctrl+V, the other computer receives it too")
Say("pageChanged", "途中でページが変わったので、入れていません", "The page changed in the meantime, so nothing was filled in")

; 入力
Say("filled", "ID とパスワードを入れました。確かめてからサインインしてください", "Username and password filled in. Check them, then sign in")
Say("filledPassword", "パスワードを入れました。確かめてからサインインしてください", "Password filled in. Check it, then sign in")
Say("idOnly", "ID を入れました。パスワード欄が出たら、もう一度 {1}", "Username filled in. When the password field appears, press {1} again")
Say("idOnlyUnsure", "ID を入れました。パスワード欄と確かめられなかったので、パスワードは入れていません。パスワード欄をクリックして、もう一度 {1}", "Username filled in. The next field could not be confirmed as a password field, so it was left alone. Click the password field and press {1} again")
Say("notPassword", "パスワード欄と確かめられないので、入れていません。パスワード欄をクリックして、もう一度 {1}", "This could not be confirmed as a password field, so nothing was filled in. Click the password field and press {1} again")
Say("idNotEmpty", "ID 欄に別の文字が入っているか、ID 欄が選ばれていません。ID 欄を空にしてクリックし、もう一度 {1}", "The username field is not empty or not selected. Clear it, click it, and press {1} again")
Say("idNotFocused", "ID 欄が選ばれていません。ID 欄をクリックして、もう一度 {1}", "The username field is not selected. Click it and press {1} again")
Say("noOrigin", "元の窓に戻れなかったので、入れていません", "Could not return to the original window, so nothing was filled in")
Say("interrupted", "別の窓が前面に来たので、入力をやめました", "Another window came to the front, so filling was stopped")
Say("fieldMoved", "パスワード欄が選ばれていないので、入れていません。パスワード欄をクリックして、もう一度 {1}", "The password field is no longer selected, so nothing was filled in. Click it and press {1} again")
Say("touched", "途中で操作があったので、パスワードは入れていません。パスワード欄をクリックして、もう一度 {1}", "You clicked or typed in the meantime, so the password was not filled in. Click the password field and press {1} again")
Say("copyFailed", "パスワードをコピーできなかったので、入れていません。もう一度 {1}", "The password could not be copied, so nothing was filled in. Press {1} again")
Say("learned", "次から {1} では「{2}」を探します", "From now on, {1} will search for “{2}”")

; コピー
Say("copied", "コピーしました。{1} 秒後に消します（{2} で残す）", "Copied. It will be cleared in {1} seconds ({2} to keep)")
Say("pasted", "貼り付けました。{1} 秒後にクリップボードから消します（{2} で残す）", "Pasted. The clipboard will be cleared in {1} seconds ({2} to keep)")
Say("plainField", "パスワード欄と確かめられないので、貼り付けていません。それでも入れるなら Ctrl+V（{1} 秒後に消します。{2} で残す）", "This could not be confirmed as a password field, so nothing was pasted. Press Ctrl+V if you still want it there (cleared in {1} seconds, {2} to keep)")
Say("kept", "クリップボードを残します", "The clipboard will be kept")
Say("clearedNow", "クリップボードを消しました", "The clipboard was cleared")
Say("clipBusy", "ほかのアプリがクリップボードを使っています。少し待ってから、もう一度試してください", "Another app is using the clipboard. Wait a moment and try again")

; 右下のアイコンのメニュー
Say("menuOpen", "パスワードマネージャーを開く`t{1}", "Open the password manager`t{1}")
Say("menuClear", "クリップボードを消す", "Clear the clipboard")
Say("menuAutoStart", "Windows の起動時に動かす", "Start with Windows")
Say("menuSettings", "設定", "Settings")
Say("menuGuide", "使い方", "How to use")
Say("menuCheck", "動作の確認", "Check for problems")
Say("menuExit", "終了", "Exit")

; 使い方の窓
Say("guideTitle", "使い方", "How to use")
Say("guideSetup", "準備", "Setup")
Say("guideReady", "Google パスワード マネージャーを開けます。", "Google Password Manager is ready to open.")
Say("guideNoChrome", "Google Chrome が見つかりません。Chrome を入れてから、もう一度開いてください。", "Google Chrome was not found. Install Chrome, then open this again.")
Say("guideNotReady", "Chrome で一度だけ、パスワードマネージャーをアプリとして登録してください。`n`n1.  下のアドレスを Chrome のアドレス欄に貼り付けて開く`n2.  「ショートカットを追加」を押す`n3.  出てきた窓で「インストール」`n`n登録が終わると、この表示が変わります。", "Register the password manager as an app in Chrome. You only do this once.`n`n1.  Paste the address below into Chrome's address bar and open it`n2.  Choose Add shortcut`n3.  Choose Install in the window that appears`n`nThis message changes when it is done.")
Say("guideCopy", "アドレスをコピー", "Copy address")
Say("guideCopied", "コピーしました", "Copied")
Say("guideSteps", "1.  ログイン画面の ID 欄をクリックして {1}`n2.  Windows Hello を通す`n3.  入った ID とパスワードを確かめて、サインインする`n`n設定と終了は、画面右下の赤いアイコンを右クリック。見えなければ「∧」の中です。", "1.  Click the username field on a sign-in screen and press {1}`n2.  Pass Windows Hello`n3.  Check the username and password, then sign in`n`nFor settings and exit, right-click the red icon at the bottom right of the screen. If you do not see it, look under “∧”.")
Say("guideHowTo", "ログインするとき", "Signing in")
Say("close", "閉じる", "Close")

; 設定の窓
Say("setTitle", "設定", "Settings")
Say("setHotkey", "呼び出すキー", "Shortcut")
Say("setChange", "変える", "Change")
Say("setPress", "新しいキーを押す（Esc でやめる）", "Press new keys (Esc to cancel)")
Say("setFailed", "設定を保存できませんでした。{1} に書き込めるか確かめてください。", "The settings could not be saved. Check that {1} can be written to.")
Say("setHotkeyBad", "{1} は使えません。ほかのアプリが使っていることがあります。別のキーを選んでください。", "{1} cannot be used. Another app may be using it. Choose different keys.")
Say("setNeedModifier", "Ctrl、Alt、Shift、Windows キーのどれかと組み合わせてください。", "Combine it with Ctrl, Alt, Shift or the Windows key.")
Say("setFill", "ID とパスワードを続けて入れる", "Fill in the username and password together")
Say("setProbe", "欄の種類がわからないアプリにもパスワードを入れる（1文字打って伏せ字の欄か確かめる）", "Also fill in passwords in apps that do not reveal field types (types one character to check that the field is masked)")
Say("setClear", "コピーを消すまで", "Clear copies after")
Say("setSeconds", "秒", "seconds")
Say("setProfile", "Chrome のプロファイル", "Chrome profile")
Say("setAutoStart", "Windows の起動時に動かす", "Start with Windows")
Say("setLanguage", "表示の言語", "Language")
Say("setLangAuto", "Windows に合わせる", "Same as Windows")
Say("setServices", "アプリごとの検索語", "Search term for each app")
Say("setLearn", "検索し直して選んだサービスを覚える", "Remember the service when I search for a different one")
Say("setApp", "アプリ", "App")
Say("setTerm", "検索語", "Search term")
Say("setAdd", "追加", "Add")
Say("setEdit", "書き換える", "Edit")
Say("setDelete", "消す", "Delete")
Say("setAskApp", "アプリの実行ファイル名（例: steam.exe）", "The app's file name (for example: steam.exe)")
Say("setAskTerm", "{1} で検索する語", "Search term for {1}")
Say("save", "保存", "Save")
Say("cancel", "やめる", "Cancel")

; 動作の確認の窓
Say("checkTitle", "動作の確認", "Check for problems")
Say("checkRunning", "調べています。パスワードマネージャーが一度開きます。", "Checking. The password manager will open once.")
Say("checkNote", "この結果に、アカウントやサービスの名前は含まれません。", "These results do not include any account or service names.")
Say("checkCopy", "結果をコピー", "Copy results")
Say("checkLog", "動作の記録をファイルに残す（パスワード、ID、サービス名は書かない）", "Keep a log file (passwords, usernames and service names are never written)")
Say("checkLogOpen", "記録を開く", "Open log")
Say("checkOk", "正常", "OK")
Say("checkNg", "異常", "Problem")
Say("checkApp", "このアプリ", "This app")
Say("checkChrome", "Google Chrome", "Google Chrome")
Say("checkInstalled", "アプリとしての登録", "Registered as an app")
Say("checkWindow", "窓を見つける", "Finding the window")
Say("checkPage", "いまの画面を読む", "Reading the page")
Say("checkSearch", "検索欄を操作する", "Using the search box")
Say("checkNotRegistered", "「使い方」の準備を見てください", "See Setup in “How to use”")
Say("checkNoInput", "文字を入れられない", "Could not enter text")
Say("checkMissing", "見つからない", "Not found")
