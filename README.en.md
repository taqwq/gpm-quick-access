# GPM Quick Access

[日本語](README.md)

Fills usernames and passwords saved in Google Password Manager into sign-in screens of Windows apps. Press `Ctrl+Shift+Space`, pass Windows Hello, and both are filled in on the screen you came from.

Chrome's autofill does not work outside the browser. This saves you from opening the password manager, searching, and copying twice for desktop apps such as Steam or Epic Games.

This is an unofficial tool and is not affiliated with Google.

## Install

You need Windows 10 or 11 (64-bit) and Google Chrome.

1. Open `GpmQuickAccess-(version)-setup.exe`. If “Windows protected your PC” appears, choose **More info** → **Run anyway**. It appears because the file is not code-signed ([how to verify it](SECURITY.md#downloads))
2. The “How to use” window opens. If the password manager is not registered as an app in Chrome yet, follow the steps shown there. You only do this once

Administrator rights are not needed. To use it without installing, extract `GpmQuickAccess-(version)-portable.zip` and open `GpmQuickAccess.exe`.

## Use

1. Click the username field on a sign-in screen and press `Ctrl+Shift+Space`
2. Pass Windows Hello
3. Check the username and password, then press the sign-in button yourself

The service is found from the app's file name. If no single result has that full name, click the one to use (if it was the only result, it opens by itself from then on). If a service has several accounts, press the number shown on the screen.

| To do this | Do that |
|---|---|
| The wrong service appears, or none | Search again and click the one to use. The app will use it from then on |
| Username and password are on separate screens | When the username is in, go to the next screen and press `Ctrl+Shift+Space` again (within 2 minutes) |
| Go back without doing anything | Press `Ctrl+Shift+Space` in the password manager |
| Copy without pasting | Hold `Shift` while pressing a copy button (if Windows Hello appears, keep holding until it is done) |
| Keep the clipboard | Press `Ctrl+Shift+Backspace` before it is cleared (within 10 seconds) |
| Settings, problem check, exit | Right-click the red icon at the bottom right of the screen (if you do not see it, look under “∧”) |

## Troubleshooting

Right-click the icon and choose **Check for problems** to see where it stops.

| Symptom | Cause and fix |
|---|---|
| Nothing happens | Another app uses the same keys. Choose different keys in **Settings** |
| “…is running as administrator” | Windows does not allow keys to be sent there. Copy, then paste with `Ctrl+V` |
| Only the username is filled in | The next field could not be confirmed as a password field. Click it and press `Ctrl+Shift+Space` again |
| It opens as a Chrome tab | Go to `chrome://apps`, right-click Google Password Manager and choose **Open in window** |

In terminals, editors and Office, the two are not filled in together. Only the one you copy is pasted. Nothing is pasted into remote desktop apps.

## Security

- Chrome's stored data is never read. The tool only presses buttons on the password manager's page
- Passwords are never read. Before pasting, the field is checked to be masked
- In browsers, filling works only on pages on the saved domain, including its parent domain and subdomains
- The clipboard is cleared after 10 seconds, even if the tool crashes
- The network is not used

See [SECURITY.md](SECURITY.md#english) for details, including what this cannot protect against.

## Uninstall

Windows **Settings** → **Apps** → **Installed apps** → GPM Quick Access → **Uninstall**. The settings file is removed too. Chrome and your saved passwords are not touched.

If you extracted the zip file, turn off **Start with Windows** and choose **Exit** from the icon, then delete the folder and `%APPDATA%\GpmQuickAccess`.

## Settings file

Options that are not in the settings window go into `%APPDATA%\GpmQuickAccess\config.ini`. A `config.ini` next to the program is used instead if there is one. Restart the tool after editing.

| `[General]` option | Default | Meaning |
|---|---|---|
| `KeepKey` | `^+Backspace` | Keys that keep the clipboard (`^` Ctrl, `+` Shift, `!` Alt, `#` Windows) |
| `AfterCopy` | `minimize` | What happens to the password manager window afterwards. `close` closes it |
| `SessionMinutes` | `3` | Copies made later than this are not pasted |
| `PasteDelayMs` | `150` | Wait before filling, in milliseconds. Raise it if an app misses the input |

## Development

Written in AutoHotkey v2. Opening `GpmQuickAccess.ahk` with AutoHotkey runs it directly.

- Local tests: `powershell -ExecutionPolicy Bypass -File tests\run.ps1` (one Chrome window with a mock page opens)
- On push, GitHub Actions builds the program and installer, then tests them against mock sign-in screens and the real Google Password Manager page with dummy accounts. The files are under Artifacts on the run page
- The tests against the real page also run weekly, so a Chrome update that changes the page is noticed
- To raise the version, change `APP_VERSION` in `GpmQuickAccess.ahk` and `CHANGELOG.md`

See [THIRD-PARTY.md](THIRD-PARTY.md) for third-party software and trademarks.
