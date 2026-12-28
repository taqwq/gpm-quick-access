// 本物の GPM の画面を、空の Chrome と偽のアカウントで用意する。GitHub の Windows でだけ使う
// （アプリとして登録するとスタートメニューに残るので、普段使いの PC では動かさない）。
// 使い方: node real-gpm.mjs 言語。用意できたら ready と出し、標準入力が閉じるまで開いておく
import { spawn } from 'node:child_process';
import { existsSync } from 'node:fs';
if (!process.env.GITHUB_ACTIONS) { console.error('GitHub の Windows でだけ動かしてください'); process.exit(2); }
const lang = process.argv[2] || 'ja';
const exe = ['C:/Program Files/Google/Chrome/Application/chrome.exe', process.env.LOCALAPPDATA + '/Google/Chrome/Application/chrome.exe'].find(existsSync);
const chrome = spawn(exe, ['--remote-debugging-pipe', '--no-first-run', '--no-default-browser-check', '--force-renderer-accessibility',
  '--user-data-dir=' + process.env.RUNNER_TEMP + '\\real-gpm-' + lang, '--lang=' + lang, 'about:blank'], { stdio: ['ignore', 'ignore', 'ignore', 'pipe', 'pipe'] });
const sleep = ms => new Promise(r => setTimeout(r, ms));
let n = 0, buffer = '';
const waiting = new Map();
chrome.stdio[4].on('data', chunk => {
  buffer += chunk;
  for (let i; (i = buffer.indexOf('\0')) >= 0; buffer = buffer.slice(i + 1)) {
    const message = JSON.parse(buffer.slice(0, i));
    waiting.get(message.id)?.(message);
    waiting.delete(message.id);
  }
});
const send = (method, params = {}, sessionId) => new Promise((ok, ng) => {
  const id = ++n;
  waiting.set(id, m => m.error ? ng(new Error(method + ': ' + m.error.message)) : ok(m.result));
  chrome.stdio[3].write(JSON.stringify({ id, method, params, sessionId }) + '\0');
});
const accounts = [
  ['https://store.testservice.com/login', 'dummy-user', 'dummy-secret-123'],
  ['https://multi.com/', 'first-user', 'first-secret'],
  ['https://multi.com/', 'second-user', 'second-secret'],
  ['https://other.com/', '', 'no-name-secret'],
];
const { targetId } = await send('Target.createTarget', { url: 'about:blank' });
const { sessionId } = await send('Target.attachToTarget', { targetId, flatten: true });
await send('Page.navigate', { url: 'chrome://password-manager/passwords' }, sessionId);
await sleep(3000);
const added = await send('Runtime.evaluate', { awaitPromise: true, returnByValue: true, expression: `(async () => {
  for (const [url, username, password] of ${JSON.stringify(accounts)})
    await chrome.passwordsPrivate.addPassword({ url, username, password, note: '', useAccountStore: false });
  return (await chrome.passwordsPrivate.getCredentialGroups()).length })()` }, sessionId);
console.log('groups', JSON.stringify(added.result));
let installed = false;
for (const p of [{ manifestId: 'chrome://password-manager/' }, { manifestId: 'chrome://password-manager/', installUrlOrBundleUrl: 'chrome://password-manager/passwords' }])
  try { await send('PWA.install', p, sessionId); installed = true; break; } catch (e) { console.log(e.message); }
if (installed) {
  await send('PWA.changeAppUserSettings', { manifestId: 'chrome://password-manager/', displayMode: 'standalone' }, sessionId).catch(e => console.log(e.message));
  await send('PWA.launch', { manifestId: 'chrome://password-manager/' }).catch(e => console.log(e.message));
  await sleep(2000);
}
console.log(installed ? 'ready' : 'not installed');
process.stdin.resume();
await new Promise(r => { process.stdin.on('end', r); process.stdin.on('close', r); });
chrome.kill();
