# 安全性 / Security

[English below](#english)

## このツールが触れるもの

| もの | 扱い |
|---|---|
| Chrome の保存データ | 読まない。GPM の画面にあるボタンを、Windows の画面読み上げ用の仕組み（UI Automation）で代わりに押すだけ |
| パスワード | 中身を読まない。GPM がクリップボードに入れたものを、そのまま貼り付ける |
| ユーザー名 | GPM の画面から読み、入力欄に入ったかを確かめるのに使う。保存も記録もしない |
| Windows Hello | 使う人が通す。代わりに通すことも、省くこともしない |
| ネットワーク | 使わない。更新の確認も、利用状況の送信もしない |
| 保存するもの | 設定ファイル1つ。使う人が、検索し直して選んだときと、1件だけ見つかったものを選んだときに、アプリの実行ファイル名とサービス名の組が書かれる（設定で止められる） |

## 起こりうることと対処

| 起こりうること | 対処 | 残る弱み |
|---|---|---|
| パスワードが普通の入力欄に入る | 貼り付ける直前に、伏せ字の欄かどうかを Windows に聞く。入力欄を見せるアプリなのに伏せ字の欄が無ければ入れない | 欄の種類を教えないアプリ（Steam など）では、1文字打って読み戻せないことで判断する。中身をコピーさせない普通の欄や、反応がとても遅いアプリの普通の欄、ボタンなどとは区別できない。使う人が自分でコピーしたときは、1文字打つ確認をせずに貼り付ける。設定で、こうしたアプリに入れないようにできる |
| 途中で別の窓が前に出る | キーを送るたびに前面の窓を確かめ、違えば止める。貼り付けのキーは一度にまとめて送る | 確かめてからキーが届くまでの、ごく短い間は防げない |
| 途中で使う人が別の欄を選ぶ | 欄の種類がわかるアプリでは、選び直してもう一度確かめる。わからないアプリでは、クリックかキー入力があれば止める | |
| 途中でやめたあと、別の用で GPM を開く | ほかの窓に 5 秒移っていたら、やめたものとみなして何も入れない | |
| 偽のログインページに入る | ブラウザーでは、表示中のページと、GPM に保存されているサイトのドメインが同じか親子のときだけ入れる。入れる直前にも、ページが変わっていないか確かめる。ページの中に作られた偽のアドレス欄は読まない | デスクトップアプリは実行ファイル名で見分ける。同じ名前を付けた偽のアプリは見分けられない |
| 別のサービスのパスワードが入る | 検索の結果が1件でも、名前がアプリ名と丸ごと合わなければ開かず、使う人に選んでもらう。選んだものは、次から自動で開く | |
| クリップボードの履歴やほかの PC に残る | パスワードには、履歴と同期の対象から外す印を Chrome が付ける。このツールが書く ID にも同じ印を付ける | 欄の種類を教えないアプリでは、ID を確かめるときにアプリ側がコピーするため、ID が履歴に残ることがある。ユーザー名のコピーのボタンを自分で押したときも残る |
| 印を無視して、クリップボードを見張るソフトがある | 10 秒で消す | 消えるまでの間は読まれうる。`Ctrl+Shift+Space` を使わずに GPM でコピーし、すぐに Chrome の別の窓へ移ったときは消えない |
| ツールが異常終了して消し残す | 消す予定がある間だけ見張りの処理を別に動かし、本体が消えたら代わりに消す | 両方が同時に止められた場合は残る |
| 遠隔操作の画面に入れて、相手の PC に渡る | リモート デスクトップなどの窓には、何も貼り付けない | クリップボードを共有する設定なら、使う人が自分でコピーしたものは渡る |
| 記録から漏れる | 動作の記録は、ふだんは書かない。書く設定にしても、パスワード、ID、サービス名、窓の題名は書かない（自動の試験で確かめている） | |
| 別のプログラムが GPM の窓のふりをする | Chrome の窓で、識別名が GPM のものだけを相手にする | 同じ Windows の利用者として悪意のあるソフトが動いている場合は、このツールでは守れない |

Windows で悪意のあるソフトが動いている状態は、対象にしていません。その状態では、GPM の画面もクリップボードも、このツールの有無に関係なく読まれます。

## 配布物

実行ファイルに電子署名はありません。Windows の警告（SmartScreen）が出ます。配布元のページにある `SHA256SUMS.txt` と、手元のファイルのハッシュ値が同じことを確かめられます。

```powershell
Get-FileHash .\GpmQuickAccess-*-setup.exe
```

実行ファイルは、GitHub Actions が、版とハッシュ値を決めた道具だけを使って作ります（`build/build.ps1`）。

## 問題を見つけたら

パスワードが漏れる問題は、公開の場所に書かず、リポジトリの Security タブの「Report a vulnerability」から知らせてください。

---

<a id="english"></a>
## English

### What this tool touches

- **Chrome's stored data**: never read. It presses the buttons on the Google Password Manager page through UI Automation, the Windows accessibility interface.
- **Passwords**: never read. Whatever Google Password Manager puts on the clipboard is pasted as is.
- **Usernames**: read from the page and used to check that the right field was filled. Not stored or logged.
- **Windows Hello**: always passed by you. It is never bypassed.
- **Network**: not used. No update checks, no telemetry.
- **Stored data**: one settings file. When you search for a different service and pick it, or pick the only result, the app's file name and the service name are saved there. You can turn this off.

### Risks and what is done about them

| Risk | Mitigation | What remains |
|---|---|---|
| The password goes into a normal text field | Right before pasting, Windows is asked whether the selected field is masked. If an app reveals its fields and none is masked, nothing is pasted | Apps that do not reveal field types (such as Steam) are tested by typing one character and trying to read it back. A normal field that blocks copying, one in a very slow app, or a button looks the same. When you press the copy button yourself, the password is pasted without that test. You can turn filling off for such apps |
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
