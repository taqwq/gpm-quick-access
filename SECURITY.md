# 安全性 / Security

[English below](#english)

## このツールが扱う情報

| 項目 | 扱い方 |
|---|---|
| Chrome の保存データ | 読み取らない。パスワードマネージャーの画面にあるボタンを、Windows の UI Automation（画面読み上げソフトなどが使う機能）で代わりに押すだけ |
| パスワード | 読み取らない。パスワードマネージャーがクリップボードにコピーしたものを、そのまま貼り付ける |
| ID（ユーザー名） | パスワードマネージャーの画面から読み取り、正しく入力されたかの確認に使う。保存もログへの記録もしない |
| パスワードマネージャーの画面 | 探している間は、ウィンドウを透明にして操作する。選ぶ必要があるときと、うまく進まないときは表示する（設定で、いつも表示するようにできる） |
| Windows Hello | 利用者が本人確認をする。ツールが省略したり、代わりに操作したりすることはない |
| ネットワーク | 使わない。更新の確認も、利用状況の送信もしない |
| 保存するもの | 設定ファイル1つ。利用者がサービスを選ぶと、アプリの実行ファイル名とサービス名の組み合わせを記録する（この記録は設定でオフにできる） |

## 想定しているリスクと対策

| リスク | 対策 | 防ぎきれないこと |
|---|---|---|
| パスワードが通常の入力欄に入力される | 貼り付ける直前に、パスワード欄かどうかを Windows に問い合わせる。入力欄の情報を取得できるアプリでパスワード欄が見つからなければ、入力しない | 入力欄の情報を取得できないアプリでは、1文字入力して、読み取れなければパスワード欄とみなす。コピーを禁止している通常の入力欄、反応が極端に遅いアプリの入力欄、ボタンなどとは区別できない。設定で、こうしたアプリには入力しないようにできる。利用者が自分でコピーした場合は、この確認をせずに貼り付ける |
| 入力の途中で別のウィンドウに切り替わる | キーを送るたびに手前のウィンドウを確認し、違っていれば中止する | 確認してからキーが届くまでの一瞬は防げない |
| 入力の途中で別の欄が選ばれる | 入力欄の情報を取得できるアプリでは、パスワード欄を選び直して再確認する。取得できないアプリでは、クリックやキー入力があれば中止する | |
| 途中でやめたあと、別の目的でパスワードマネージャーを開く | ほかのウィンドウに切り替えて5秒たったら、自動入力を中止する | |
| 偽のログインページに入力される | ブラウザーでは、開いているページと、パスワードを保存したサイトのドメインが同じか、親子関係にあるときだけ入力する。入力の直前にも、ページが変わっていないか確認する。ページの中に作られた偽のアドレスバーは無視する | デスクトップアプリは実行ファイル名で判断するため、同じ名前の偽アプリは見分けられない |
| 別のサービスのパスワードが入力される | 検索結果が1件でも、アプリ名と完全に一致する言葉が含まれていなければ、利用者に選んでもらう。選んだサービスは、次回から自動で開く | |
| クリップボードの履歴に残る、ほかの PC に同期される | Chrome は、コピーしたパスワードを履歴と同期の対象から外す。このツールがコピーする ID も同じ扱いにする | 入力欄の情報を取得できないアプリでは、ID の確認にアプリ側のコピー機能を使うため、ID が履歴に残ることがある。ユーザー名のコピーボタンを自分で押した場合も残る |
| 別のソフトがクリップボードを監視している | 10秒後に消去する | 消去されるまでは読み取られる可能性がある。また、`Ctrl+Shift+Space` を使わずにパスワードをコピーし、すぐに Chrome の別のウィンドウへ切り替えた場合は消去されない |
| ツールが異常終了し、コピーした内容が残る | 消去を待っている間だけ監視用のプロセスを動かし、ツールが終了していたら代わりに消去する | 両方が同時に終了した場合は残る |
| リモートデスクトップなどで、ID やパスワードが接続先の PC に渡る | リモート操作の画面には入力しない | クリップボードを共有する設定の場合、自分でコピーした内容は接続先にも渡る |
| ログから漏れる | ログは初期設定ではオフ。オンにしても、パスワード、ID、サービス名、ウィンドウのタイトルは記録しない（自動テストで確認している） | |
| 別のプログラムがパスワードマネージャーになりすます | Chrome のウィンドウのうち、識別名が Google パスワード マネージャーのものだけを操作する | 同じ Windows アカウントで悪意のあるソフトが動いている場合は防げない |

PC がマルウェアに感染している場合は、対策の対象外です。その場合は、このツールを使っていなくても、パスワードマネージャーの画面やクリップボードを読み取られる可能性があります。

## 配布物

実行ファイルには電子署名がないため、実行するときに Windows の警告（SmartScreen）が表示されます。配布ページの `SHA256SUMS.txt` に書かれたハッシュ値と、次のコマンドの結果が同じなら、配布したものと同じファイルです。

```powershell
Get-FileHash .\GpmQuickAccess-*-setup.exe
```

実行ファイルは GitHub Actions で作っています。ビルドに使うツールは、バージョンとハッシュ値を固定しています（`build/build.ps1`）。

## 問題を見つけたら

パスワードの漏えいにつながる問題は、公開の Issue には書かず、リポジトリの Security タブにある「Report a vulnerability」から報告してください。

---

<a id="english"></a>
## English

### What this tool touches

- **Chrome's stored data**: never read. It presses the buttons on the Google Password Manager page through UI Automation, the Windows accessibility interface.
- **Passwords**: never read. Whatever Google Password Manager puts on the clipboard is pasted as is.
- **Usernames**: read from the page and used to check that the right field was filled. Not stored or logged.
- **The password manager window**: made transparent while the tool is searching in it. It is shown when you need to choose, or when something does not go as expected. You can choose to always show it in the settings.
- **Windows Hello**: always passed by you. It is never bypassed.
- **Network**: not used. No update checks, no telemetry.
- **Stored data**: one settings file. When you search for a different service and pick it, or pick the only result, the app's file name and the service name are saved there. You can turn this off.

### Risks and what is done about them

| Risk | Mitigation | What remains |
|---|---|---|
| The password goes into a normal text field | Right before pasting, Windows is asked whether the selected field is masked. If an app reveals its fields and none is masked, nothing is pasted | Apps that do not reveal field types are tested by typing one character and trying to read it back. A normal field that blocks copying, one in a very slow app, or a button looks the same. When you press the copy button yourself, the password is pasted without that test. You can turn filling off for such apps |
| Another window comes to the front | The front window is checked before every keystroke, and the paste is sent in one go | A very short gap between the check and the keystroke |
| You select another field midway | Where field types are known, the field is selected and checked again. Elsewhere, any click or key press stops the fill | |
| You give up midway and open the password manager for something else | After 5 seconds in another window, the fill is cancelled | |
| A fake sign-in page | In browsers, filling requires the page to be on the saved domain, or on a parent domain or subdomain of it. This is checked again right before filling. Fake address bars inside the page are ignored | Desktop apps are recognized by file name, so a fake app with the same name is not detected |
| Another service's password is used | A single search result is opened only if its name contains the app's full name. Otherwise you choose, and your choice is opened automatically from then on | |
| Clipboard history and sync | Chrome marks copied passwords to be left out of both. Usernames written by this tool carry the same marks | In apps that do not reveal field types, checking the username makes the app copy it, so it may stay in the history. The same goes for pressing “copy username” yourself |
| Software that ignores those marks | The clipboard is cleared after 10 seconds | It can be read until then. If you copy in the password manager without using `Ctrl+Shift+Space` and switch to another Chrome window at once, it is not cleared |
| The tool crashes before clearing | A second process runs while a copy is waiting to be cleared, and clears it if the tool disappears | Nothing helps if both are killed at once |
| Remote desktop sharing the clipboard | Nothing is pasted into remote desktop windows | If clipboard sharing is on, what you copy yourself is shared |
| Logs | Off by default. Passwords, usernames, service names and window titles are never written, and automated tests check this | |

Malware running under your own Windows account is out of scope. It can read the password manager's page and the clipboard whether or not this tool is installed.

### Downloads

The files are not code-signed, so Windows SmartScreen will show a warning. Compare the file's hash with `SHA256SUMS.txt`:

```powershell
Get-FileHash .\GpmQuickAccess-*-setup.exe
```

The files are built by GitHub Actions from tools pinned by version and hash (`build/build.ps1`).

### Reporting a problem

If you find a way for a password to leak, please do not post it publicly. Use “Report a vulnerability” on the repository's Security tab.
