# padmouse

Use a **Nintendo Switch 2 Pro Controller** (wired, USB) as a mouse on Windows, without Steam.
One small C file and two short install scripts. No drivers to install, no network access, nothing runs
in the background except padmouse itself (about 30 KB).

| Control | In mouse mode |
|---|---|
| Left stick | Move the cursor |
| Right stick | Scroll (up/down and left/right) |
| L | Left click (hold to drag) |
| R | Right click |
| Capture | Switch between mouse mode and controller mode |

In **controller mode** padmouse does nothing with your input, so games read the controller as usual.
The controller's player lights show the mode: **all four lit = mouse mode**, **one lit = controller mode**.

Tested on Windows 11 with a Switch 2 Pro Controller connected by USB cable.

---

## Contents

1. [Quick start](#1-quick-start)
2. [Everyday use](#2-everyday-use)
3. [Configuration](#3-configuration)
4. [Start with Windows](#4-start-with-windows)
5. [Uninstall](#5-uninstall)
6. [Troubleshooting](#6-troubleshooting)
7. [Security and privacy](#7-security-and-privacy)
8. [How it works](#8-how-it-works)

---

## 1. Quick start

### 1.1 Get a C compiler (one time)

padmouse is shipped as source code, so you compile it yourself. That takes about a minute.

1. Install **MSYS2** from <https://www.msys2.org/>. Keep the default folder, `C:\msys64`.
2. Open **MSYS2 UCRT64** from the Start menu and run:
   ```
   pacman -S mingw-w64-ucrt-x86_64-gcc
   ```
   Answer `Y` when asked.

### 1.2 Download padmouse

Either click **Code → Download ZIP** on this page and extract it, or:

```
git clone https://github.com/jfalvarez1/padmouse.git
```

### 1.3 Build

Double-click **`build.cmd`** in the padmouse folder. It creates `padmouse.exe` next to it.

If MSYS2 is not in `C:\msys64`, open `build.cmd` in Notepad and change the `set PATH=` line.

### 1.4 Install (recommended)

Double-click **`install.cmd`** and click **Yes** on the Windows permission prompt.

This:

- copies `padmouse.exe` to `C:\Program Files\padmouse\`
- creates a scheduled task named **padmouse** that starts it **with administrator rights, without a
  prompt every time**
- puts a **padmouse** shortcut on your desktop
- starts padmouse

Why administrator rights? Windows does not let a normal program move the mouse or click inside windows
that run as administrator (Task Manager, installers, admin terminals). Running padmouse as administrator
fixes that. See [Security and privacy](#7-security-and-privacy) for what this does and does not allow.

### 1.5 Use it

Plug in the controller with a USB cable that carries data. Within a second or two the lights switch to
**all four lit**, and the left stick moves the cursor.

> Prefer not to install? Just run `padmouse.exe` from the build folder. Everything works, except it
> cannot click inside windows running as administrator.

---

## 2. Everyday use

- **Start:** double-click the **padmouse** shortcut on the desktop. If it is already running, nothing
  new opens.
- **Toggle mode:** press **Capture**. The lights change.
- **Tray icon:** padmouse shows a small icon in the notification area (you may need to click the `^`
  arrow to see it). Hover over it to see the mode, **left-click** it to toggle the mode, and
  **right-click → Exit padmouse** to quit.
- **Unplugging:** you can unplug and replug the controller at any time; padmouse wakes it up again
  automatically.

---

## 3. Configuration

All settings are `#define` lines near the top of **`padmouse.c`**. Open it in any text editor
(Notepad is fine), change the values, then **run `build.cmd` again, and run `install.cmd` again** if you
installed it, so the new `padmouse.exe` is copied to Program Files.

### 3.1 Speed and feel

| Setting | Default | What it does |
|---|---|---|
| `MAX_SPEED` | `1600.0` | Cursor speed in pixels per second with the stick pushed all the way. Higher = faster. |
| `CURVE` | `2.0` | How speed grows with stick tilt. `1.0` = straight line; `2.0`–`3.0` = slow and precise near the center, fast at the edge. |
| `DEADZONE` | `0.12` | How much of the stick's travel near the center is ignored (0.12 = 12 %). Raise it if the cursor drifts on its own. |
| `SCROLL_SPEED` | `1200.0` | Scrolling speed at full tilt, in wheel units per second. 120 units = one notch of a normal mouse wheel. |
| `SCROLL_STEP` | `30` | Smallest scroll step sent at once. Use `120` for old programs that only understand whole wheel notches. |
| `START_IN_MOUSE_MODE` | `1` | `1` = start in mouse mode, `0` = start in controller mode. |

Windows' own pointer settings (**Settings → Bluetooth & devices → Mouse → Mouse pointer speed**, and
"Enhance pointer precision") also affect the cursor, the same way they affect a real mouse.

### 3.2 Buttons

| Setting | Default | What it does |
|---|---|---|
| `CLICK_LEFT` | `BTN_L` | Button for left click |
| `CLICK_RIGHT` | `BTN_R` | Button for right click |
| `TOGGLE_MODE` | `BTN_CAPTURE` | Button that switches between mouse mode and controller mode |

You can use any of these names:

| Name | Button | Name | Button |
|---|---|---|---|
| `BTN_A` | A | `BTN_UP` | D-pad up |
| `BTN_B` | B | `BTN_DOWN` | D-pad down |
| `BTN_X` | X | `BTN_LEFT` | D-pad left |
| `BTN_Y` | Y | `BTN_RIGHT` | D-pad right |
| `BTN_L` | L | `BTN_PLUS` | + |
| `BTN_R` | R | `BTN_MINUS` | − |
| `BTN_ZL` | ZL | `BTN_HOME` | Home |
| `BTN_ZR` | ZR | `BTN_CAPTURE` | Capture |
| `BTN_LSTICK` | Left stick click | `BTN_C` | C |
| `BTN_RSTICK` | Right stick click | `BTN_GL` / `BTN_GR` | Back buttons GL / GR |

Examples:

```c
#define CLICK_LEFT  BTN_ZR      /* click with the triggers instead */
#define CLICK_RIGHT BTN_ZL
#define TOGGLE_MODE BTN_HOME    /* toggle with Home instead of Capture */
```

Good choices for `TOGGLE_MODE` are buttons that games rarely use (Capture, C, Home), because the game
still sees that button press too.

The A/B/X/Y names come from the button positions used by SDL's driver (bottom = B, right = A,
left = Y, top = X). If two of them seem swapped on your controller, swap the names.

### 3.3 Lights

| Setting | Default | What it does |
|---|---|---|
| `LED_MOUSE` | `0x0f` | Light pattern in mouse mode (all four) |
| `LED_CONTROLLER` | `0x01` | Light pattern in controller mode (one) |

Each of the four lowest bits is one light, so any value from `0x00` (all off) to `0x0f` (all on) works.

---

## 4. Start with Windows

Run the installer with the `-StartAtLogon` option: open a terminal in the padmouse folder and run

```
install.cmd -StartAtLogon
```

padmouse then starts by itself when you sign in. Run `install.cmd` without the option to turn this off
again.

---

## 5. Uninstall

Double-click **`uninstall.cmd`** and click **Yes** on the permission prompt. It stops padmouse and removes
the scheduled task, `C:\Program Files\padmouse\` and the desktop shortcut. Your downloaded source folder
is not touched; delete it yourself if you like.

---

## 6. Troubleshooting

| Problem | What to do |
|---|---|
| Nothing happens, lights don't change | Make sure it is plugged in by **USB** (Bluetooth is not supported) with a cable that carries data, not a charge-only cable. Check that padmouse is running (tray icon). Unplug and replug the controller. |
| Cursor stops working while a "Do you want to allow this app to make changes" prompt is open | That is Windows protecting the prompt. Nothing can click it except a real mouse or keyboard, even when running as administrator. Answer it with your mouse or keyboard. |
| Cursor stops working over Task Manager or other admin windows | padmouse is running without administrator rights. Use `install.cmd`, then start padmouse from the desktop shortcut. |
| "padmouse is already running" | It is already in the tray. Right-click the tray icon → Exit padmouse first if you want to restart it. |
| Cursor drifts by itself | Raise `DEADZONE` (for example to `0.18`) and rebuild. |
| Too fast or too slow | Change `MAX_SPEED`, or Windows' pointer speed setting. |
| `build.cmd` fails or prints nothing | MSYS2 or its gcc is missing, or MSYS2 is not in `C:\msys64`. See [1.1](#11-get-a-c-compiler-one-time) and [1.3](#13-build). |
| `install.cmd` says padmouse.exe was not found | Run `build.cmd` first. |

---

## 7. Security and privacy

- **No network code.** padmouse uses only these Windows libraries: `kernel32`, `advapi32` (to check
  whether it runs as administrator), `user32`, `shell32`, `setupapi`, `hid`, `winusb` and the C runtime. It never connects to the internet or the local network,
  and it never opens a port, so nobody can connect to it.
- **Nothing is stored or sent.** padmouse writes no files, no logs and no registry settings. The
  installer creates only the Program Files folder, the scheduled task and the desktop shortcut, and the
  uninstaller removes all three.
- **What administrator mode means.** When installed, padmouse runs with administrator rights so it can
  click inside admin windows. To keep that safe:
  - the installed `padmouse.exe` lives in `C:\Program Files\padmouse\`, which only administrators can
    change, so other software running under your account cannot swap it for something else and have the
    task run that with admin rights;
  - the scheduled task can only be created or changed by an administrator;
  - the scheduled task only ever starts that one file; it accepts no commands and nothing can be
    passed into it.
- **Read it before you run it.** `padmouse.c`, `install.ps1` and `uninstall.ps1` are short and plain;
  you are encouraged to read them before building or installing. The install scripts run PowerShell with
  `-ExecutionPolicy Bypass` for that one run only, because Windows blocks downloaded scripts by default;
  this does not change your system's policy.

---

## 8. How it works

Over USB the Switch 2 Pro Controller sends **no input at all** until it receives an initialization sequence
on its second USB interface (which Windows already drives with its built-in WinUSB driver). padmouse:

1. finds the controller (USB vendor `057E`, product `2069`);
2. opens its WinUSB interface, reads the stick calibration from the controller's memory, sends the
   initialization sequence, sets the player lights, and closes the interface again so other programs can
   use it;
3. reads the controller's input reports (about 250 per second) from its HID interface;
4. in mouse mode, turns stick positions and button presses into mouse movement, wheel and clicks with the
   Windows `SendInput` function.

If no input arrives for 1.5 seconds (for example after unplugging), padmouse starts again from step 1.

When started without administrator rights and the installed task exists, `padmouse.exe` asks Windows to
run the task and then exits, so the shortcut always ends up with the administrator copy.

---

## Credits

The USB initialization bytes, the calibration addresses and the input report layout come from SDL's
`src/joystick/hidapi/SDL_hidapi_switch2.c` (zlib license, code contributed by Valve Corporation).

## License

MIT, see [`LICENSE`](LICENSE).
