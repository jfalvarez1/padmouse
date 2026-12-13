# padmouse

Use a **Nintendo Switch 2 Pro Controller** (wired, USB) as a mouse on Windows, without Steam.
One small C file, no dependencies beyond Windows itself, about 28 KB compiled.

| Control | Mouse mode |
|---|---|
| Left stick | Move the cursor |
| Right stick | Scroll (up/down and left/right) |
| L | Left click (hold to drag) |
| R | Right click |
| Capture | Toggle mouse mode / controller mode |

In controller mode padmouse does nothing, so games read the controller as usual.
The player LEDs show the mode: all four lit = mouse mode, one lit = controller mode.
A tray icon shows the mode too; left-click it to toggle, right-click it to exit.

## Why it needs a program at all

Over USB this controller sends no input until it receives an initialization sequence on its
second (WinUSB) interface. padmouse sends that sequence, then reads the controller's HID reports.
It closes the WinUSB interface again right after, so other software can still talk to the controller.

## Build

Needs [MSYS2](https://www.msys2.org/) with the UCRT64 gcc (`pacman -S mingw-w64-ucrt-x86_64-gcc`).

```
build.cmd
```

`build.cmd` expects MSYS2 in its default place, `C:\msys64`; edit the `PATH` line if yours is elsewhere.

Cursor speed, scroll speed, curve and dead zone are `#define`s at the top of `padmouse.c`.

## Limits

- USB only; Bluetooth is not supported.
- Tested with the Switch 2 Pro Controller (USB ID `057E:2069`) only.
- Windows does not let a normal program send mouse input to windows running as administrator,
  so padmouse cannot click in those unless it runs as administrator too.

## Credits

The USB initialization bytes and the input report layout come from SDL's
`src/joystick/hidapi/SDL_hidapi_switch2.c` (zlib license, contributed by Valve Corporation).

## License

MIT, see `LICENSE`.
