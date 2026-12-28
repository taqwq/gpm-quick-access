# GPM Quick Access

A small Windows tool that fills usernames and passwords saved in Google Password Manager into the sign-in screens of Windows apps with one shortcut. It is unofficial and not affiliated with Google. ([日本語](README.md))

## What it solves

Chrome's autofill does not work outside the browser. To sign in to desktop apps such as Steam or Epic Games, you have to open the password manager, find the service, then copy and paste the username and the password one by one. With this tool, you press `Ctrl+Shift+Space` and pass Windows Hello.

## How it works

- **Passwords are never read**: Chrome's stored data is not touched. The tool only presses the buttons on the official page (`src/Gpm.ahk`). You always pass Windows Hello yourself, and the network is not used.
- **No per-app setup**: The service is found from the app's file name (`src/Guess.ahk`). Input fields are found through UI Automation, the Windows accessibility interface.
- **Checks before filling**: Right before pasting, the field is checked to be masked (`src/Fill.ahk`). In browsers, filling works only on pages on the saved domain.
- **Nothing left on the clipboard**: It is cleared after 10 seconds. If the tool crashes, a separate watcher clears it (`src/Clip.ahk`).
- **Chrome updates are noticed**: Once a week, GitHub Actions runs the tool on Windows against the real Google Password Manager with dummy accounts (`tests/real-gpm.mjs`).

See [SECURITY.md](SECURITY.md#english) for details, including what this cannot protect against.

## Install

You need Windows 10 or 11 (64-bit) and Google Chrome. Administrator rights are not needed.

1. Download `GpmQuickAccess-(version)-setup.exe` from [Releases](https://github.com/taqwq/gpm-quick-access/releases/latest) and open it. If “Windows protected your PC” appears, choose **More info** → **Run anyway**. It appears because the file is not code-signed ([how to verify it](SECURITY.md#downloads))
2. Follow the “How to use” window to register the password manager as an app in Chrome. You only do this once

To use it without installing, extract `GpmQuickAccess-(version)-portable.zip` and open `GpmQuickAccess.exe`.

## Use

1. Open a sign-in screen and press `Ctrl+Shift+Space`
2. Pass Windows Hello (skipped if you have just done it)
3. Check the username, then press the sign-in button yourself

If the username is not filled in, click the username field and press `Ctrl+Shift+Space` again.

The password manager is shown, in a small window, only when the service cannot be narrowed down to one. Click the one to use in the list. If it has several accounts, press the number shown on the screen.

| To do this | Do that |
|---|---|
| The wrong service appears, or none | Search again and click the one to use. The app will use it from then on. When you are asked for a number, press `0` first |
| Username and password are on separate screens | Go to the next screen and press `Ctrl+Shift+Space` again (within 2 minutes) |
| Cancel and go back | Press `Ctrl+Shift+Space` again, or `Esc` when you are asked for a number |
| Copy without pasting | Hold `Shift` while pressing a copy button (until Windows Hello is done) |
| Keep the clipboard | Press `Ctrl+Shift+Backspace` before it is cleared |
| Settings, problem check, exit | Right-click the red icon at the bottom right of the screen (if you do not see it, look under “∧”) |

## Notes

- Nothing can be typed into apps running as administrator. Copy, then paste with `Ctrl+V`.
- If only the username is filled in, the next field could not be confirmed as a password field. Click it and press `Ctrl+Shift+Space` again.
- In terminals, editors and Office, only the one you copy is pasted. Nothing is pasted into remote desktop apps.
- If it opens as a Chrome tab, go to `chrome://apps`, right-click Google Password Manager and choose **Open in window**.
- A Chrome update that changes the page may break the tool. Right-click the icon and choose **Check for problems** to see where it stops.

## Uninstall

Remove it from Windows **Settings** → **Apps** → **Installed apps**. The settings file is removed too. Passwords saved in Chrome are not touched.

If you extracted the zip file, right-click the icon, turn off **Start with Windows** and choose **Exit**, then delete the folder and `%APPDATA%\GpmQuickAccess`.

## Settings file

Options that are not in the settings window go under `[General]` in `%APPDATA%\GpmQuickAccess\config.ini`. Restart the tool after editing. A `config.ini` next to `GpmQuickAccess.exe` is used instead if there is one.

| Option | Default | Meaning |
|---|---|---|
| `KeepKey` | `^+Backspace` | Keys that keep the clipboard (`^` Ctrl, `+` Shift, `!` Alt, `#` Windows) |
| `AfterCopy` | `minimize` | What happens to the password manager window afterwards. `close` closes it |
| `SessionMinutes` | `3` | Copies made later than this are not pasted |
| `PasteDelayMs` | `150` | Wait before filling, in milliseconds |

## Development

Written in AutoHotkey v2. Opening `GpmQuickAccess.ahk` with AutoHotkey runs it directly.

```powershell
powershell -ExecutionPolicy Bypass -File tests\run.ps1
```

Only the tests that do not bring windows to the front run locally. On push, GitHub Actions builds the program and installer, then tests everything from filling sign-in screens to installing and uninstalling.

```
GpmQuickAccess.ahk  the overall flow (opening, filling, copying)
src/                page control, service guessing, filling, clipboard, settings, windows
build/              program, installer, icon
tests/              tests with mock sign-in screens and the real password manager
```

## License

MIT License (`LICENSE`). The program file includes the AutoHotkey runtime (GPL-2.0). See [THIRD-PARTY.md](THIRD-PARTY.md) for third-party software and trademarks.
