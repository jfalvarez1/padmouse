# padmouse

Use a **Nintendo Switch 2 Pro Controller** (wired, USB) as a mouse on Windows, without Steam.
One small C file, a settings file and two short install scripts. No drivers to install, no network
access, nothing runs in the background except padmouse itself (about 40 KB).

| Control | In mouse mode (default settings) |
|---|---|
| Left stick | Move the cursor |
| Right stick | Scroll (up/down and left/right) |
| L | Left click (hold to drag) |
| R | Right click |
| Left stick click | Ctrl+click (opens links in a new tab, or in terminals that need Ctrl+click) |
| Capture | Switch between mouse mode and controller mode |

Every button can be remapped to mouse buttons, keys or key combinations in `padmouse.ini`; see
[Configuration](#3-configuration).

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

Optional: `tests\run.cmd` builds and runs the tests for the `padmouse.ini` reader.

### 1.4 Install (recommended)

Double-click **`install.cmd`** and click **Yes** on the Windows permission prompt.

This:

- copies `padmouse.exe` and `padmouse.ini` to `C:\Program Files\padmouse\` (an existing
  `padmouse.ini` there is kept, so reinstalling does not reset your settings)
- creates a scheduled task named **padmouse** that starts it **with administrator rights, without a
  prompt every time**
- puts a **padmouse** shortcut on your desktop
- starts padmouse

Why administrator rights? Windows does not let a normal program move the mouse or click inside windows
that run as administrator (Task Manager, installers, admin terminals). Running padmouse as administrator
fixes that. See [Security and privacy](#7-security-and-privacy) for what this does and does not allow.

> **Caveat: padmouse cannot answer Windows permission prompts.** Even as administrator it cannot move
> the cursor or click on a "Do you want to allow this app to make changes to your device?" prompt.
> Keep a real mouse or keyboard nearby for those. See
> [Permission prompts](#61-permission-prompts-cannot-be-used-with-padmouse).

### 1.5 Use it

Plug in the controller with a USB cable that carries data. Within a second or two the lights switch to
**all four lit**, and the left stick moves the cursor.

> Prefer not to install? Just run `padmouse.exe` from the build folder. Everything works, except it
> cannot click inside windows running as administrator.

---

## 2. Everyday use

- **Start:** double-click the **padmouse** shortcut on the desktop. If it is already running, nothing
  new opens.
- **Toggle mode:** press **Capture**. You get three signs of the new mode: a small label pops up in the
  bottom-right corner for 2 seconds ("Mouse mode" / "Controller mode"), a short two-note sound plays
  (rising = mouse mode, falling = controller mode), and the lights change. All three can be changed or
  turned off; see [Configuration](#3-configuration).
- **Tray icon:** padmouse shows a small icon in the notification area (you may need to click the `^`
  arrow to see it). Hover over it to see the mode and **left-click** it to toggle the mode.
  **Right-click** it for **Edit settings** and **Exit padmouse**.
- **Unplugging:** you can unplug and replug the controller at any time; padmouse wakes it up again
  automatically.

---

## 3. Configuration

All settings live in **`padmouse.ini`**, a plain text file next to `padmouse.exe`. No rebuilding needed.

**To change settings:** right-click the tray icon → **Edit settings**. Notepad opens the file. Change it,
**save**, and padmouse picks up the change within a second. If a line has a mistake, padmouse shows a
message naming the line, and ignores just that line.

Where the file is:

- installed with `install.cmd`: `C:\Program Files\padmouse\padmouse.ini`. Only administrators can change
  files there (see [Security](#7-security-and-privacy)), so your editor needs administrator rights to
  save it. **Edit settings** starts Notepad from padmouse, which runs as administrator. If Notepad
  still says it cannot save, start Notepad with **Run as administrator** and open the file from there.
- not installed: next to `padmouse.exe` in the folder you built it in.

If the file is missing, padmouse uses the defaults shown below. To reset an installed copy to the
defaults, delete `C:\Program Files\padmouse\padmouse.ini` and run `install.cmd` again.

Lines starting with `;` are comments.

### 3.1 `[mouse]`: speed and feel

| Setting | Default | What it does |
|---|---|---|
| `cursor_speed` | `1600` | Cursor speed in pixels per second with the stick pushed all the way (1 to 20000). |
| `curve` | `2.0` | How speed grows with tilt (0.2 to 5). `1` = straight line; `2`–`3` = slow and precise near the center, fast at the edge. |
| `deadzone` | `0.12` | Part of the stick's travel near the center that is ignored (0 to 0.9; 0.12 = 12 %). Raise it if the cursor drifts by itself. |
| `scroll_speed` | `1200` | Scroll speed at full tilt in wheel units per second (0 to 20000). 120 units = one notch of a mouse wheel. |
| `scroll_step` | `30` | Smallest scroll step sent at once (1 to 120). Use `120` for old programs that only understand whole notches. |
| `start_in_mouse_mode` | `1` | `1` = start in mouse mode, `0` = start in controller mode. Read when padmouse starts. |

Windows' own pointer settings (**Settings → Bluetooth & devices → Mouse → Mouse pointer speed**, and
"Enhance pointer precision") also affect the cursor, the same way they affect a real mouse.

### 3.2 `[sticks]`: which stick does what

| Setting | Default | Values |
|---|---|---|
| `cursor` | `left` | `left`, `right` or `none` |
| `scroll` | `right` | `left`, `right` or `none` |

For example `cursor = right` and `scroll = left` swaps the sticks.

### 3.3 `[buttons]`: mapping

Each line is `button = action`:

```ini
[buttons]
L = left_click
R = right_click
LSTICK = ctrl+left_click
CAPTURE = toggle
```

If the file has a `[buttons]` section, **only the buttons listed there do something**; leave a button
out to make it do nothing. Button actions work only in mouse mode, except `toggle`, which works in both.

**Buttons**

| Name | Button | Name | Button |
|---|---|---|---|
| `A` `B` `X` `Y` | Face buttons | `UP` `DOWN` `LEFT` `RIGHT` | D-pad |
| `L` `R` | Shoulder buttons | `PLUS` `MINUS` | + and − |
| `ZL` `ZR` | Triggers | `HOME` `CAPTURE` | Home and Capture |
| `LSTICK` `RSTICK` | Pressing a stick in | `C` | C button |
| `GL` `GR` | Back buttons | | |

**Actions**

| Kind | Names |
|---|---|
| Mouse buttons | `left_click` `right_click` `middle_click` `mouse_back` `mouse_forward` |
| Letters and digits | `a` … `z`, `0` … `9` |
| Function keys | `f1` … `f24` |
| Other keys | `enter` `esc` `tab` `space` `backspace` `delete` `insert` `home` `end` `pageup` `pagedown` `up` `down` `left` `right` `printscreen` `menu` |
| Media keys | `volume_up` `volume_down` `mute` `play_pause` `next_track` `prev_track` `browser_back` `browser_forward` `browser_refresh` |
| Modifiers | `ctrl` `shift` `alt` `win` |
| Mode | `toggle`: switch between mouse mode and controller mode |

Combine keys with `+`: up to four keys plus one mouse button, for example `ctrl+left_click`, `alt+tab`,
`ctrl+shift+t` or `win+d`. Upper or lower case does not matter.

**Holding:** while you hold the controller button, the keys and mouse button stay held, and they are
let go in reverse order when you release it. So holding L drags, and holding a button set to `alt+tab`
keeps the app switcher open.

**Stick clicks:** when `LSTICK` or `RSTICK` is mapped to something, that stick stops moving the cursor
(or scrolling) while you press it in, so pressing the stick does not nudge the cursor off a link.

**More examples**

```ini
ZL = mouse_back          ; browser back
ZR = mouse_forward       ; browser forward
A = enter
B = esc
RSTICK = middle_click    ; open link in new tab / close tab
MINUS = alt+tab
PLUS = win
UP = volume_up
DOWN = volume_down
Y = ctrl+t               ; new tab
X = ctrl+w               ; close tab
HOME = toggle            ; toggle with Home as well as Capture
```

Good buttons for `toggle` are ones games rarely use (Capture, C, Home), because in controller mode the
game still sees that press too.

The A/B/X/Y names come from the button positions used by SDL's driver (bottom = B, right = A,
left = Y, top = X). If two of them seem swapped on your controller, swap them in the file.

### 3.4 `[lights]`

| Setting | Default | What it does |
|---|---|---|
| `mouse_mode` | `0xf` | Light pattern in mouse mode (all four) |
| `controller_mode` | `0x1` | Light pattern in controller mode (one) |

Each of the four lowest bits is one light, so any value from `0x0` (all off) to `0xf` (all on) works.

While another program that talks to the controller directly is open (for example the Dolphin emulator),
Windows lets only that program set the lights, so they do not change when you toggle. padmouse keeps
trying once a second and the lights catch up as soon as that program closes. The label and the sound
still show the mode in the meantime.

### 3.5 `[overlay]`: on-screen status label

| Setting | Default | What it does |
|---|---|---|
| `show` | `toggle` | `toggle` = pop up for a moment when the mode changes; `always` = stay on screen all the time (it then also shows "Controller not connected" when the controller is unplugged); `off` = never |
| `seconds` | `2` | How long the label stays up after a toggle (0.5 to 30). Used with `show = toggle`. |
| `position` | `bottom-right` | `bottom-right`, `bottom-left`, `top-right`, `top-left`, `bottom-center` or `top-center`. It sits just inside the screen edge, above the taskbar. |
| `font_size` | `12` | Text size in points (8 to 48). |

The label is click-through and never takes the keyboard focus, so it cannot get in the way of what you
are doing. It shows on the main screen. If it does not show up over a game, switch the game to
borderless or windowed mode.

### 3.6 `[sound]`

| Setting | Default | What it does |
|---|---|---|
| `toggle` | `1` | `1` = short two-note sound when the mode changes (rising = mouse mode, falling = controller mode); `0` = silent |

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
| Cursor stops working while a "Do you want to allow this app to make changes" prompt is open | Expected; see [6.1](#61-permission-prompts-cannot-be-used-with-padmouse). Answer the prompt with a real mouse or keyboard. |
| Cursor stops working over Task Manager or other admin windows | padmouse is running without administrator rights. Use `install.cmd`, then start padmouse from the desktop shortcut. |
| "padmouse is already running" | It is already in the tray. Right-click the tray icon → Exit padmouse first if you want to restart it. |
| Lights do not change when toggling | Another program that talks to the controller directly (for example Dolphin) is open; see [3.4](#34-lights). The label and sound still show the mode. |
| Cursor drifts by itself | Raise `deadzone` in `padmouse.ini` (for example to `0.18`). |
| Too fast or too slow | Change `cursor_speed` in `padmouse.ini`, or Windows' pointer speed setting. |
| A button does nothing | In mouse mode, only buttons listed under `[buttons]` in `padmouse.ini` do something. Check the spelling; padmouse shows a message for lines it cannot read. |
| Notepad cannot save `padmouse.ini` | The installed file is in Program Files. Start Notepad with **Run as administrator** and open `C:\Program Files\padmouse\padmouse.ini`. |
| `build.cmd` fails or prints nothing | MSYS2 or its gcc is missing, or MSYS2 is not in `C:\msys64`. See [1.1](#11-get-a-c-compiler-one-time) and [1.3](#13-build). |
| `install.cmd` says padmouse.exe was not found | Run `build.cmd` first. |

### 6.1 Permission prompts cannot be used with padmouse

When something asks for administrator rights, Windows shows the "Do you want to allow this app to make
changes to your device?" prompt (User Account Control). While it is open, **padmouse cannot move the
cursor, click or press keys**, even when installed as administrator. When the prompt closes, padmouse
works again by itself.

This is deliberate on Windows' part: the prompt runs on a separate, locked screen (the "secure
desktop") that ignores input from every program, so malware cannot click "Yes" for itself. Only real
input devices work there.

**What to do:** answer the prompt with a real mouse, or with the keyboard: the **arrow keys** (or
**Tab**) move between the buttons and **Enter** presses the selected one.

**Why padmouse does not work around it:** the only way around it would be to turn off the secure
desktop for these prompts, rebuild padmouse as a Windows "UIAccess" accessibility app, and sign it with
your own certificate that Windows is told to trust. Each of those weakens your PC's security (fake
prompts become easier, and anyone who obtained that certificate's key could make programs your PC
trusts), so padmouse leaves this protection in place.

---

## 7. Security and privacy

- **No network code.** padmouse uses only these Windows libraries: `kernel32`, `advapi32` (to check
  whether it runs as administrator), `user32`, `gdi32` (to draw the status label), `shell32`, `winmm`
  (to play the toggle sound), `setupapi`, `hid`, `winusb` and the C runtime. It never connects to the internet or the local network,
  and it never opens a port, so nobody can connect to it.
- **Nothing is stored or sent.** padmouse only reads `padmouse.ini`; it writes no files, no logs and no
  registry settings. The installer creates only the Program Files folder, the scheduled task and the
  desktop shortcut, and the uninstaller removes all three.
- **What administrator mode means.** When installed, padmouse runs with administrator rights so it can
  click inside admin windows. To keep that safe:
  - the installed `padmouse.exe` lives in `C:\Program Files\padmouse\`, which only administrators can
    change, so other software running under your account cannot swap it for something else and have the
    task run that with admin rights;
  - the scheduled task can only be created or changed by an administrator;
  - the scheduled task only ever starts that one file; it accepts no commands and nothing can be
    passed into it;
  - `padmouse.ini` sits in the same admin-only folder. That matters because a button mapping makes
    padmouse type keys with administrator rights; keeping the file admin-only means other software
    cannot quietly remap a button into a harmful key sequence.
- **Not installed?** A copy run straight from the build folder runs with your normal rights and reads
  `padmouse.ini` from that folder, so it can do nothing your account could not do already.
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
3. reads the controller's input reports (about 250 per second) from its HID interface. It understands
   both the report format it asks for (`0x09`) and the one that SDL-based programs such as the Dolphin
   emulator switch the controller to (`0x05`), and the controller stays in that format after such a
   program closes;
4. in mouse mode, turns stick positions and button presses into mouse movement, wheel, clicks and key
   presses (as mapped in `padmouse.ini`) with the Windows `SendInput` function.

padmouse checks once a second whether `padmouse.ini` has changed, and reloads it if so.

If no usable input arrives for 1.5 seconds (for example after unplugging, or when another program
switches the controller to a format padmouse does not know), padmouse starts again from step 1.

When started without administrator rights and the installed task exists, `padmouse.exe` asks Windows to
run the task and then exits, so the shortcut always ends up with the administrator copy.

---

## Credits

The USB initialization bytes, the calibration addresses and the input report layout come from SDL's
`src/joystick/hidapi/SDL_hidapi_switch2.c` (zlib license, code contributed by Valve Corporation).

## License

MIT, see [`LICENSE`](LICENSE).
