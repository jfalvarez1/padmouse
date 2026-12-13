/* padmouse: Switch 2 Pro Controller (USB) as a mouse.
   Left stick = cursor, right stick = scroll, L = left click, R = right click,
   Capture = toggle mouse/controller mode.
   USB init byte sequences and report layout follow SDL's src/joystick/hidapi/SDL_hidapi_switch2.c (zlib license). */
#define WIN32_LEAN_AND_MEAN
#ifndef _WIN32_WINNT
#define _WIN32_WINNT 0x0A00
#endif
#ifndef UNICODE
#define UNICODE
#endif
#ifndef _UNICODE
#define _UNICODE
#endif
#include <windows.h>
#include <shellapi.h>
#include <setupapi.h>
#include <winusb.h>
#include <hidsdi.h>
#include <math.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

#define MAX_SPEED   1600.0  /* cursor pixels per second at full tilt */
#define CURVE       2.0     /* 1 = linear, higher = finer control near center */
#define DEADZONE    0.12    /* fraction of stick travel ignored around center */
#define SCROLL_SPEED 1200.0 /* wheel units per second at full tilt (120 = one notch) */
#define SCROLL_STEP  30     /* smallest wheel delta sent at once */
#define START_IN_MOUSE_MODE 1

#define LED_CONTROLLER 0x01 /* player LED pattern in controller mode */
#define LED_MOUSE      0x0f /* all four LEDs in mouse mode */

/* Button = (report byte << 8) | bit, per SDL's HandleSwitchProState.
   Face buttons are named from SDL's positions (bottom = B, right = A, left = Y, top = X). */
#define BTN_B       0x0301
#define BTN_A       0x0302
#define BTN_Y       0x0304
#define BTN_X       0x0308
#define BTN_R       0x0310
#define BTN_ZR      0x0320
#define BTN_PLUS    0x0340
#define BTN_RSTICK  0x0380
#define BTN_DOWN    0x0401
#define BTN_RIGHT   0x0402
#define BTN_LEFT    0x0404
#define BTN_UP      0x0408
#define BTN_L       0x0410
#define BTN_ZL      0x0420
#define BTN_MINUS   0x0440
#define BTN_LSTICK  0x0480
#define BTN_HOME    0x0501
#define BTN_CAPTURE 0x0502
#define BTN_GR      0x0504
#define BTN_GL      0x0508
#define BTN_C       0x0510

#define CLICK_LEFT  BTN_L
#define CLICK_RIGHT BTN_R
#define TOGGLE_MODE BTN_CAPTURE

#define REPORT_PRO   0x09
#define TASK_NAME    L"padmouse"

#define WM_TRAY  (WM_APP + 1)
#define WM_MODE  (WM_APP + 2)
#define ID_EXIT  1

static const GUID SW2_WINUSB_GUID = {0x6F13725E, 0xEF0E, 0x4FD3, {0xAE, 0x5F, 0xB2, 0xDE, 0x98, 0x9E, 0xC8, 0x25}};
static const wchar_t *MATCH = L"vid_057e&pid_2069";

static volatile LONG g_mouse_mode = START_IN_MOUSE_MODE;
static volatile LONG g_quit = 0;
static HWND g_wnd;
static NOTIFYICONDATAW g_nid;
static UINT g_taskbar_created;

typedef struct {
    int neutral_x, neutral_y, max_x, max_y, min_x, min_y;
} StickCal;

typedef struct {
    StickCal left, right;
} PadCal;

typedef struct {
    HANDLE file;
    WINUSB_INTERFACE_HANDLE usb;
    UCHAR in, out;
} Bulk;

static int find_path(const GUID *g, wchar_t *out, size_t outlen)
{
    HDEVINFO di = SetupDiGetClassDevsW(g, NULL, NULL, DIGCF_PRESENT | DIGCF_DEVICEINTERFACE);
    SP_DEVICE_INTERFACE_DATA ifd;
    int ok = 0;

    if (di == INVALID_HANDLE_VALUE)
        return 0;
    ifd.cbSize = sizeof ifd;
    for (DWORD i = 0; !ok && SetupDiEnumDeviceInterfaces(di, NULL, g, i, &ifd); i++) {
        DWORD need = 0;
        SP_DEVICE_INTERFACE_DETAIL_DATA_W *d;
        SetupDiGetDeviceInterfaceDetailW(di, &ifd, NULL, 0, &need, NULL);
        d = malloc(need);
        if (!d)
            break;
        d->cbSize = sizeof *d;
        if (SetupDiGetDeviceInterfaceDetailW(di, &ifd, d, need, NULL, NULL)) {
            wchar_t low[512];
            wcsncpy(low, d->DevicePath, 511);
            low[511] = 0;
            _wcslwr(low);
            if (wcsstr(low, MATCH)) {
                wcsncpy(out, d->DevicePath, outlen - 1);
                out[outlen - 1] = 0;
                ok = 1;
            }
        }
        free(d);
    }
    SetupDiDestroyDeviceInfoList(di);
    return ok;
}

static void bulk_close(Bulk *b)
{
    if (b->usb)
        WinUsb_Free(b->usb);
    if (b->file && b->file != INVALID_HANDLE_VALUE)
        CloseHandle(b->file);
    memset(b, 0, sizeof *b);
}

static int bulk_open(Bulk *b)
{
    wchar_t path[512];
    USB_INTERFACE_DESCRIPTOR id;
    ULONG to_out = 1000, to_in = 100;

    memset(b, 0, sizeof *b);
    if (!find_path(&SW2_WINUSB_GUID, path, 512))
        return 0;
    b->file = CreateFileW(path, GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE,
                          NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL | FILE_FLAG_OVERLAPPED, NULL);
    if (b->file == INVALID_HANDLE_VALUE) {
        b->file = NULL;
        return 0;
    }
    if (!WinUsb_Initialize(b->file, &b->usb) || !WinUsb_QueryInterfaceSettings(b->usb, 0, &id)) {
        bulk_close(b);
        return 0;
    }
    for (UCHAR i = 0; i < id.bNumEndpoints; i++) {
        WINUSB_PIPE_INFORMATION pi;
        if (WinUsb_QueryPipe(b->usb, 0, i, &pi) && pi.PipeType == UsbdPipeTypeBulk) {
            if (USB_ENDPOINT_DIRECTION_IN(pi.PipeId))
                b->in = pi.PipeId;
            else
                b->out = pi.PipeId;
        }
    }
    if (!b->in || !b->out) {
        bulk_close(b);
        return 0;
    }
    WinUsb_SetPipePolicy(b->usb, b->out, PIPE_TRANSFER_TIMEOUT, sizeof to_out, &to_out);
    WinUsb_SetPipePolicy(b->usb, b->in, PIPE_TRANSFER_TIMEOUT, sizeof to_in, &to_in);
    return 1;
}

static int bulk_send(Bulk *b, const UCHAR *data, ULONG len)
{
    ULONG done = 0;
    return WinUsb_WritePipe(b->usb, b->out, (PUCHAR)data, len, &done, NULL) ? (int)done : -1;
}

static int bulk_recv(Bulk *b, UCHAR *data, ULONG len)
{
    ULONG total = 0;
    while (len > 0) {
        ULONG want = len > 64 ? 64 : len, got = 0;
        if (!WinUsb_ReadPipe(b->usb, b->in, data, want, &got, NULL))
            return total ? (int)total : -1;
        total += got;
        len -= got;
        data += got;
        if (got < want)
            break;
    }
    return (int)total;
}

static int command(Bulk *b, const UCHAR *data, ULONG len)
{
    UCHAR reply[0x40];
    if (bulk_send(b, data, len) < 0)
        return 0;
    bulk_recv(b, reply, sizeof reply);
    return 1;
}

static int read_flash(Bulk *b, ULONG addr, UCHAR out[0x40])
{
    UCHAR cmd[16] = {0x02, 0x91, 0x00, 0x01, 0x00, 0x08, 0x00, 0x00, 0, 0, 0, 0, 0, 0, 0, 0};
    UCHAR buf[0x50] = {0};
    cmd[12] = (UCHAR)addr;
    cmd[13] = (UCHAR)(addr >> 8);
    cmd[14] = (UCHAR)(addr >> 16);
    cmd[15] = (UCHAR)(addr >> 24);
    if (bulk_send(b, cmd, sizeof cmd) < 0 || bulk_recv(b, buf, sizeof buf) < (int)sizeof buf)
        return 0;
    memcpy(out, buf + 0x10, 0x40);
    return 1;
}

static void parse_cal(StickCal *c, const UCHAR *d)
{
    c->neutral_x = d[0] | ((d[1] & 0x0F) << 8);
    c->neutral_y = (d[1] >> 4) | (d[2] << 4);
    c->max_x = d[3] | ((d[4] & 0x0F) << 8);
    c->max_y = (d[4] >> 4) | (d[5] << 4);
    c->min_x = d[6] | ((d[7] & 0x0F) << 8);
    c->min_y = (d[7] >> 4) | (d[8] << 4);
}

static int set_led(UCHAR pattern)
{
    UCHAR led[16] = {0x09, 0x91, 0x00, 0x07, 0x00, 0x08, 0x00, 0x00, 0, 0, 0, 0, 0, 0, 0, 0};
    Bulk b;
    int ok;
    if (!bulk_open(&b))
        return 0;
    led[8] = pattern;
    ok = command(&b, led, sizeof led);
    bulk_close(&b);
    return ok;
}

static int controller_init(PadCal *cal)
{
    static const UCHAR s0[] = {0x07, 0x91, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00};
    static const UCHAR s1[] = {0x0c, 0x91, 0x00, 0x02, 0x00, 0x04, 0x00, 0x00, 0x27, 0x00, 0x00, 0x00};
    static const UCHAR s2[] = {0x11, 0x91, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00};
    static const UCHAR s3[] = {0x0a, 0x91, 0x00, 0x08, 0x00, 0x14, 0x00, 0x00,
                               0x01, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff,
                               0xff, 0x35, 0x00, 0x46, 0x00, 0x00, 0x00, 0x00,
                               0x00, 0x00, 0x00, 0x00};
    static const UCHAR s4[] = {0x0c, 0x91, 0x00, 0x04, 0x00, 0x04, 0x00, 0x00, 0x27, 0x00, 0x00, 0x00};
    static const UCHAR s5[] = {0x01, 0x91, 0x00, 0x0c, 0x00, 0x00, 0x00, 0x00};
    static const UCHAR s6[] = {0x01, 0x91, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00};
    static const UCHAR s7[] = {0x08, 0x91, 0x00, 0x02, 0x00, 0x04, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00};
    static const UCHAR fmt[] = {0x03, 0x91, 0x00, 0x0a, 0x00, 0x04, 0x00, 0x00, REPORT_PRO, 0x00, 0x00, 0x00};
    static const UCHAR start[] = {0x03, 0x91, 0x00, 0x0d, 0x00, 0x08, 0x00, 0x00,
                                  0x01, 0x00, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff};
    const UCHAR *seq[] = {s0, s1, s2, s3, s4, s5, s6, s7, fmt, start};
    const ULONG len[] = {sizeof s0, sizeof s1, sizeof s2, sizeof s3, sizeof s4,
                         sizeof s5, sizeof s6, sizeof s7, sizeof fmt, sizeof start};
    UCHAR block[0x40];
    Bulk b;

    if (!bulk_open(&b))
        return 0;
    if (read_flash(&b, 0x13080, block))
        parse_cal(&cal->left, block + 0x28);
    if (read_flash(&b, 0x130C0, block))
        parse_cal(&cal->right, block + 0x28);
    if (read_flash(&b, 0x1FC040, block) && block[0] == 0xb2 && block[1] == 0xa1)
        parse_cal(&cal->left, block + 2);
    if (read_flash(&b, 0x1FC080, block) && block[0] == 0xb2 && block[1] == 0xa1)
        parse_cal(&cal->right, block + 2);
    for (int i = 0; i < 10; i++) {
        if (!command(&b, seq[i], len[i])) {
            bulk_close(&b);
            return 0;
        }
    }
    bulk_close(&b);
    return 1;
}

static double axis(int raw, int neutral, int span_pos, int span_neg)
{
    double v = raw - neutral;
    v /= v < 0 ? (span_neg > 0 ? span_neg : 1600) : (span_pos > 0 ? span_pos : 1600);
    return v < -1 ? -1 : v > 1 ? 1 : v;
}

static double stick(const UCHAR *p, const StickCal *c, double *x, double *y)
{
    *x = axis(p[0] | ((p[1] & 0x0F) << 8), c->neutral_x, c->max_x, c->min_x);
    *y = axis((p[1] >> 4) | (p[2] << 4), c->neutral_y, c->max_y, c->min_y);
    return sqrt(*x * *x + *y * *y);
}

static double shape(double mag)
{
    if (mag > 1)
        mag = 1;
    return pow((mag - DEADZONE) / (1 - DEADZONE), CURVE);
}

static void send_button(DWORD flag)
{
    INPUT in;
    memset(&in, 0, sizeof in);
    in.type = INPUT_MOUSE;
    in.mi.dwFlags = flag;
    SendInput(1, &in, sizeof in);
}

static void send_move(int dx, int dy)
{
    INPUT in;
    memset(&in, 0, sizeof in);
    in.type = INPUT_MOUSE;
    in.mi.dx = dx;
    in.mi.dy = dy;
    in.mi.dwFlags = MOUSEEVENTF_MOVE;
    SendInput(1, &in, sizeof in);
}

static void send_wheel(DWORD flag, int delta)
{
    INPUT in;
    memset(&in, 0, sizeof in);
    in.type = INPUT_MOUSE;
    in.mi.mouseData = (DWORD)delta;
    in.mi.dwFlags = flag;
    SendInput(1, &in, sizeof in);
}

typedef struct {
    int left_down, right_down, capture_down;
    double frac_x, frac_y, wheel_x, wheel_y;
    LARGE_INTEGER last;
} PadState;

static void release_buttons(PadState *s)
{
    if (s->left_down)
        send_button(MOUSEEVENTF_LEFTUP);
    if (s->right_down)
        send_button(MOUSEEVENTF_RIGHTUP);
    s->left_down = s->right_down = 0;
}

static int pressed(const UCHAR *d, int btn)
{
    return (d[btn >> 8] & (btn & 0xFF)) != 0;
}

static void handle_report(PadState *s, const UCHAR *d, const PadCal *cal, double freq)
{
    int capture = pressed(d, TOGGLE_MODE);
    int l = pressed(d, CLICK_LEFT);
    int r = pressed(d, CLICK_RIGHT);
    LARGE_INTEGER now;
    double dt, x, y, mag;

    if (capture && !s->capture_down)
        InterlockedXor(&g_mouse_mode, 1);
    s->capture_down = capture;

    QueryPerformanceCounter(&now);
    dt = s->last.QuadPart ? (now.QuadPart - s->last.QuadPart) / freq : 0;
    s->last = now;
    if (dt > 0.05)
        dt = 0.05;

    if (!g_mouse_mode)
        return;

    if (l != s->left_down)
        send_button(l ? MOUSEEVENTF_LEFTDOWN : MOUSEEVENTF_LEFTUP);
    if (r != s->right_down)
        send_button(r ? MOUSEEVENTF_RIGHTDOWN : MOUSEEVENTF_RIGHTUP);
    s->left_down = l;
    s->right_down = r;

    mag = stick(d + 6, &cal->left, &x, &y);
    if (mag > DEADZONE) {
        double k = MAX_SPEED * shape(mag) * dt / mag;
        int ix, iy;
        s->frac_x += x * k;
        s->frac_y -= y * k;
        ix = (int)s->frac_x;
        iy = (int)s->frac_y;
        s->frac_x -= ix;
        s->frac_y -= iy;
        if (ix || iy)
            send_move(ix, iy);
    } else {
        s->frac_x = s->frac_y = 0;
    }

    mag = stick(d + 9, &cal->right, &x, &y);
    if (mag > DEADZONE) {
        double k = SCROLL_SPEED * shape(mag) * dt / mag;
        s->wheel_x += x * k;
        s->wheel_y += y * k;
    } else {
        s->wheel_x = s->wheel_y = 0;
    }
    if (fabs(s->wheel_y) >= SCROLL_STEP) {
        int n = (int)s->wheel_y;
        send_wheel(MOUSEEVENTF_WHEEL, n);
        s->wheel_y -= n;
    }
    if (fabs(s->wheel_x) >= SCROLL_STEP) {
        int n = (int)s->wheel_x;
        send_wheel(MOUSEEVENTF_HWHEEL, n);
        s->wheel_x -= n;
    }
}

static void read_reports(HANDLE h, USHORT inlen, const PadCal *cal)
{
    UCHAR *buf = calloc(1, inlen < 64 ? 64 : inlen);
    OVERLAPPED ov;
    PadState s;
    LARGE_INTEGER f;
    LONG shown_mode = -1;
    DWORD last_report = GetTickCount();

    if (!buf)
        return;
    memset(&ov, 0, sizeof ov);
    memset(&s, 0, sizeof s);
    QueryPerformanceFrequency(&f);
    ov.hEvent = CreateEventW(NULL, TRUE, FALSE, NULL);
    while (!g_quit) {
        DWORD got = 0;
        LONG mode = g_mouse_mode;

        if (mode != shown_mode) {
            if (!mode)
                release_buttons(&s);
            set_led(mode ? LED_MOUSE : LED_CONTROLLER);
            PostMessageW(g_wnd, WM_MODE, 0, 0);
            shown_mode = mode;
        }

        ResetEvent(ov.hEvent);
        if (!ReadFile(h, buf, inlen, NULL, &ov) && GetLastError() != ERROR_IO_PENDING)
            break;
        if (WaitForSingleObject(ov.hEvent, 200) != WAIT_OBJECT_0) {
            CancelIo(h);
            GetOverlappedResult(h, &ov, &got, TRUE);
            if (GetTickCount() - last_report > 1500)
                break;
            continue;
        }
        if (!GetOverlappedResult(h, &ov, &got, FALSE))
            break;
        last_report = GetTickCount();
        if (got >= 12 && buf[0] == REPORT_PRO)
            handle_report(&s, buf, cal, (double)f.QuadPart);
    }
    release_buttons(&s);
    CloseHandle(ov.hEvent);
    free(buf);
}

static DWORD WINAPI worker(LPVOID arg)
{
    (void)arg;
    while (!g_quit) {
        PadCal cal = {{2048, 2048, 1600, 1600, 1600, 1600}, {2048, 2048, 1600, 1600, 1600, 1600}};
        wchar_t path[512];
        GUID hidguid;
        HANDLE h;
        PHIDP_PREPARSED_DATA pp;
        HIDP_CAPS caps;

        HidD_GetHidGuid(&hidguid);
        if (!find_path(&hidguid, path, 512)) {
            Sleep(1000);
            continue;
        }
        controller_init(&cal);
        h = CreateFileW(path, GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE,
                        NULL, OPEN_EXISTING, FILE_FLAG_OVERLAPPED, NULL);
        if (h == INVALID_HANDLE_VALUE) {
            Sleep(1000);
            continue;
        }
        if (HidD_GetPreparsedData(h, &pp)) {
            if (HidP_GetCaps(pp, &caps) == HIDP_STATUS_SUCCESS)
                read_reports(h, caps.InputReportByteLength, &cal);
            HidD_FreePreparsedData(pp);
        }
        CloseHandle(h);
        if (!g_quit)
            Sleep(500);
    }
    set_led(LED_CONTROLLER);
    return 0;
}

static void tray_update(int add)
{
    g_nid.uFlags = NIF_ICON | NIF_TIP | NIF_MESSAGE;
    wcscpy(g_nid.szTip, g_mouse_mode ? L"padmouse: MOUSE mode (Capture toggles)"
                                     : L"padmouse: controller mode (Capture toggles)");
    Shell_NotifyIconW(add ? NIM_ADD : NIM_MODIFY, &g_nid);
}

static LRESULT CALLBACK wndproc(HWND w, UINT msg, WPARAM wp, LPARAM lp)
{
    if (msg == WM_TRAY) {
        if (LOWORD(lp) == WM_LBUTTONUP) {
            InterlockedXor(&g_mouse_mode, 1);
        } else if (LOWORD(lp) == WM_RBUTTONUP) {
            POINT p;
            HMENU m = CreatePopupMenu();
            AppendMenuW(m, MF_STRING, ID_EXIT, L"Exit padmouse");
            GetCursorPos(&p);
            SetForegroundWindow(w);
            if (TrackPopupMenu(m, TPM_RETURNCMD | TPM_RIGHTBUTTON, p.x, p.y, 0, w, NULL) == ID_EXIT)
                PostQuitMessage(0);
            DestroyMenu(m);
        }
        return 0;
    }
    if (msg == WM_MODE) {
        tray_update(0);
        return 0;
    }
    if (msg == g_taskbar_created && msg != 0) {
        tray_update(1);
        return 0;
    }
    return DefWindowProcW(w, msg, wp, lp);
}

static int is_elevated(void)
{
    HANDLE tok;
    TOKEN_ELEVATION e;
    DWORD len = 0;
    int r = 0;

    if (OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &tok)) {
        if (GetTokenInformation(tok, TokenElevation, &e, sizeof e, &len))
            r = e.TokenIsElevated != 0;
        CloseHandle(tok);
    }
    return r;
}

static int start_task(void)
{
    wchar_t sys[MAX_PATH], line[MAX_PATH + 64];
    STARTUPINFOW si;
    PROCESS_INFORMATION pi;
    DWORD code = 1;
    UINT n = GetSystemDirectoryW(sys, MAX_PATH);

    if (n == 0 || n >= MAX_PATH)
        return 0;
    _snwprintf(line, MAX_PATH + 64, L"\"%ls\\schtasks.exe\" /run /tn %ls", sys, TASK_NAME);
    line[MAX_PATH + 63] = 0;
    memset(&si, 0, sizeof si);
    si.cb = sizeof si;
    if (!CreateProcessW(NULL, line, NULL, NULL, FALSE, CREATE_NO_WINDOW, NULL, NULL, &si, &pi))
        return 0;
    if (WaitForSingleObject(pi.hProcess, 10000) == WAIT_OBJECT_0)
        GetExitCodeProcess(pi.hProcess, &code);
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
    return code == 0;
}

int WINAPI wWinMain(HINSTANCE inst, HINSTANCE prev, PWSTR cmd, int show)
{
    WNDCLASSW wc;
    HANDLE mutex, thread;
    MSG m;

    (void)prev; (void)show;
    SetDllDirectoryW(L"");
    if (!is_elevated() && !(cmd && wcsstr(cmd, L"--from-task")) && start_task())
        return 0;
    mutex = CreateMutexW(NULL, TRUE, L"Local\\padmouse-single-instance");
    if (!mutex || GetLastError() == ERROR_ALREADY_EXISTS) {
        MessageBoxW(NULL, L"padmouse is already running (see the tray icon).", L"padmouse", MB_ICONINFORMATION);
        return 0;
    }

    memset(&wc, 0, sizeof wc);
    wc.lpfnWndProc = wndproc;
    wc.hInstance = inst;
    wc.lpszClassName = L"padmouse";
    RegisterClassW(&wc);
    g_wnd = CreateWindowExW(WS_EX_TOOLWINDOW, L"padmouse", L"padmouse", WS_POPUP, 0, 0, 0, 0, NULL, NULL, inst, NULL);
    g_taskbar_created = RegisterWindowMessageW(L"TaskbarCreated");
    ChangeWindowMessageFilterEx(g_wnd, WM_TRAY, MSGFLT_ALLOW, NULL);
    ChangeWindowMessageFilterEx(g_wnd, g_taskbar_created, MSGFLT_ALLOW, NULL);

    memset(&g_nid, 0, sizeof g_nid);
    g_nid.cbSize = sizeof g_nid;
    g_nid.hWnd = g_wnd;
    g_nid.uID = 1;
    g_nid.uCallbackMessage = WM_TRAY;
    g_nid.hIcon = LoadIconW(NULL, (LPCWSTR)IDI_APPLICATION);
    tray_update(1);

    thread = CreateThread(NULL, 0, worker, NULL, 0, NULL);
    while (GetMessageW(&m, NULL, 0, 0) > 0) {
        TranslateMessage(&m);
        DispatchMessageW(&m);
    }
    InterlockedExchange(&g_quit, 1);
    WaitForSingleObject(thread, 3000);
    Shell_NotifyIconW(NIM_DELETE, &g_nid);
    CloseHandle(mutex);
    return 0;
}
