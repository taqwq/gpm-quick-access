// browser.ahk が使う偽のログインページ。どのドメインで開いても同じものを返す
import { createServer } from 'node:https';
import { readFileSync } from 'node:fs';
const page = `<!doctype html><meta charset="utf-8"><title>GPM-TEST-</title><h1>Sign in</h1>
<input id="u" autofocus autocomplete="off"><br><input id="p" type="password" autocomplete="off">
<script>const show=()=>document.title='GPM-TEST-'+location.hostname+' ['+u.value+']['+p.value+']';u.oninput=p.oninput=show;show()</script>`;
createServer({ pfx: readFileSync(process.argv[2]), passphrase: 'test' }, (q, r) => { r.setHeader('content-type', 'text/html'); r.end(page); }).listen(8443, '127.0.0.1');
