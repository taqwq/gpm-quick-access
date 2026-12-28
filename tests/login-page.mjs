// browser.ahk が使う偽のログインページ。どのドメインで開いても同じものを返す。/both は両方の欄、/id と /pw は片方だけ。
// /fake は、本物のサイトのアドレスを書いた、アドレス欄のふりをする部品を置く
import { createServer } from 'node:https';
import { readFileSync } from 'node:fs';
const user = '<input id="u" autocomplete="off"><br>', password = '<input id="p" type="password" autocomplete="off">';
const fake = '<input id="urlbar-input" class="OmniboxViewViews" value="https://login.testservice.com/" readonly>';
const page = path => `<!doctype html><meta charset="utf-8"><title>-</title>${path === '/fake' ? fake : ''}<h1>Sign in</h1>${path === '/pw' ? '' : user}${path === '/id' ? '' : password}
<script>const u=document.getElementById('u'),p=document.getElementById('p');
const show=()=>document.title='GPM-TEST-'+location.hostname+' ['+(u?u.value:'')+']['+(p?p.value:'')+']';
addEventListener('input',show);show();(u||p).focus()</script>`;
createServer({ pfx: readFileSync(process.argv[2]), passphrase: 'test' }, (q, r) => { r.setHeader('content-type', 'text/html'); r.end(page(q.url)); }).listen(8443, '127.0.0.1');
