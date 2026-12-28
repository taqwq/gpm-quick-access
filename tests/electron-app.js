// electron.ahk が使う偽のログイン画面。Steam や Discord と同じく、Chromium で作ったデスクトップアプリの代わり。
// どの欄も選ばれていない状態で開き、入った値を題名に出す
const { app, BrowserWindow } = require('electron');
const page = `<!doctype html><meta charset="utf-8"><title>-</title><h1>Sign in</h1><input id="u"><br><input id="p" type="password">
<script>const show=()=>document.title='GPM-TEST-APP ['+u.value+']['+p.value+']';addEventListener('input',show);show()</script>`;
app.setPath('userData', `${process.env.TEMP}\\gpmqa-electron-${process.pid}`);
app.whenReady().then(() => new BrowserWindow({ width: 600, height: 400 }).loadURL('data:text/html;charset=utf-8,' + encodeURIComponent(page)));
