/* Tests for switch2mouse.ini parsing, controller report decoding and the Start at sign-in entry.
   Build and run with tests\run.cmd. */
#define wWinMain switch2mouse_wWinMain_unused
#include "../switch2mouse.c"

static int fails;
#define CHECK(cond) do { if (!(cond)) { printf("FAIL line %d: %s\n", __LINE__, #cond); fails++; } } while (0)

static wchar_t tmpdir[MAX_PATH];

static void use_file(const wchar_t *name)
{
    _snwprintf(g_ini, MAX_PATH, L"%ls%ls", tmpdir, name);
    g_ini[MAX_PATH - 1] = 0;
}

static void write_bytes(const void *data, DWORD len)
{
    DWORD done = 0;
    HANDLE f = CreateFileW(g_ini, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, 0, NULL);
    if (f == INVALID_HANDLE_VALUE) {
        printf("cannot write test file\n");
        exit(2);
    }
    WriteFile(f, data, len, &done, NULL);
    CloseHandle(f);
}

static const Action *bound(const Settings *s, const char *button)
{
    return &s->bind[button_index(button)];
}

static int count_bound(const Settings *s)
{
    int n = 0;
    for (int i = 0; i < NBUTTONS; i++)
        n += s->bind[i].toggle || s->bind[i].mouse || s->bind[i].nkeys;
    return n;
}

static void test_parse_action(void)
{
    Action a;
    CHECK(parse_action("ctrl+left_click", &a) && a.nkeys == 1 && a.keys[0] == VK_CONTROL && a.mouse == 1);
    CHECK(parse_action("  Ctrl + Shift + T ", &a) && a.nkeys == 3 && a.keys[1] == VK_SHIFT && a.keys[2] == 'T');
    CHECK(parse_action("alt+tab", &a) && a.nkeys == 2 && a.keys[0] == VK_MENU && a.keys[1] == VK_TAB);
    CHECK(parse_action("f1", &a) && a.keys[0] == VK_F1);
    CHECK(parse_action("f12", &a) && a.keys[0] == VK_F12);
    CHECK(parse_action("f24", &a) && a.keys[0] == VK_F24);
    CHECK(parse_action("7", &a) && a.keys[0] == '7');
    CHECK(parse_action("mouse_forward", &a) && a.mouse == 5 && a.nkeys == 0);
    CHECK(parse_action("toggle", &a) && a.toggle);
    CHECK(parse_action("", &a) && !a.toggle && !a.mouse && !a.nkeys);
    CHECK(parse_action("a+b+c+d", &a) && a.nkeys == 4);
    CHECK(!parse_action("a+b+c+d+e", &a));
    CHECK(!parse_action("f25", &a));
    CHECK(!parse_action("f0", &a));
    CHECK(!parse_action("toggle+ctrl", &a));
    CHECK(!parse_action("left_click+right_click", &a));
    CHECK(!parse_action("ctrl+", &a));
    CHECK(!parse_action("banana", &a));
}

static void test_missing_file(void)
{
    Settings s;
    char err[1024];
    use_file(L"switch2mouse-test-missing.ini");
    DeleteFileW(g_ini);
    settings_load(&s, err, sizeof err);
    CHECK(err[0] == 0);
    CHECK(s.speed == DEF_SPEED && s.cursor_stick == 0 && s.scroll_stick == 1 && s.start_in_mouse_mode == 1);
    CHECK(bound(&s, "B")->mouse == 1 && bound(&s, "A")->mouse == 2 && bound(&s, "R")->mouse == 3);
    CHECK(bound(&s, "CAPTURE")->toggle && !bound(&s, "L")->mouse && !bound(&s, "L")->nkeys);
    CHECK(bound(&s, "LSTICK")->mouse == 1 && bound(&s, "LSTICK")->nkeys == 1 &&
          bound(&s, "LSTICK")->keys[0] == VK_CONTROL);
    CHECK(count_bound(&s) == 5);
}

static void test_shipped_file(const char *path)
{
    Settings s;
    char err[1024];
    char *text;
    MultiByteToWideChar(CP_UTF8, 0, path, -1, g_ini, MAX_PATH);
    text = read_text_file(g_ini);
    CHECK(text != NULL && strstr(text, "LSTICK = ctrl+left_click"));
    free(text);
    settings_load(&s, err, sizeof err);
    if (err[0])
        printf("shipped ini errors:\n%s", err);
    CHECK(err[0] == 0);
    CHECK(s.speed == 1600 && s.curve == 2.0 && s.deadzone == 0.12 && s.scroll_speed == 1200 && s.scroll_step == 30);
    CHECK(s.led_mouse == 0xf && s.led_controller == 0x1);
    CHECK(bound(&s, "B")->mouse == 1 && bound(&s, "A")->mouse == 2 && bound(&s, "R")->mouse == 3);
    CHECK(bound(&s, "CAPTURE")->toggle && !bound(&s, "L")->mouse && !bound(&s, "L")->nkeys);
    CHECK(bound(&s, "LSTICK")->mouse == 1 && bound(&s, "LSTICK")->keys[0] == VK_CONTROL);
    CHECK(count_bound(&s) == 5);
}

static void test_bad_file(void)
{
    static const char text[] =
        "[mouse]\r\n"                      /* 1 */
        "cursor_speed = 900 ; slower\r\n"  /* 2 */
        "curve = abc\r\n"                  /* 3: not a number */
        "bogus = 1\r\n"                    /* 4: unknown setting */
        "[sticks]\r\n"                     /* 5 */
        "cursor = right\r\n"               /* 6 */
        "scroll = sideways\r\n"            /* 7: bad stick */
        "[buttons]\r\n"                    /* 8 */
        "ZR = left_click\r\n"              /* 9 */
        "ZRR = right_click\r\n"            /* 10: unknown button */
        "A = banana\r\n"                   /* 11: unknown action */
        "no equals here\r\n"               /* 12 */
        "[lights]\r\n"                     /* 13 */
        "mouse_mode = 0x10\r\n"            /* 14: out of range */
        "[weird\r\n";                      /* 15: missing ] */
    Settings s;
    char err[1024];
    use_file(L"switch2mouse-test-bad.ini");
    write_bytes(text, sizeof text - 1);
    settings_load(&s, err, sizeof err);
    CHECK(s.speed == 900);
    CHECK(s.curve == DEF_CURVE);
    CHECK(s.cursor_stick == 1 && s.scroll_stick == 1);
    CHECK(bound(&s, "ZR")->mouse == 1);
    CHECK(count_bound(&s) == 1);
    CHECK(s.led_mouse == DEF_LED_MOUSE);
    CHECK(strstr(err, "line 3:") && strstr(err, "line 4:") && strstr(err, "line 7:"));
    CHECK(strstr(err, "line 10:") && strstr(err, "line 11:") && strstr(err, "line 12:"));
    CHECK(strstr(err, "line 14:") && strstr(err, "line 15:"));
    CHECK(!strstr(err, "line 2:") && !strstr(err, "line 6:") && !strstr(err, "line 9:"));
    DeleteFileW(g_ini);
}

static void test_overlay_and_sound(void)
{
    static const char text[] =
        "[overlay]\n"                      /* 1 */
        "show = always\n"                  /* 2 */
        "seconds = 3.5\n"                  /* 3 */
        "position = top-left\n"            /* 4 */
        "font_size = 20\n"                 /* 5 */
        "[sound]\n"                        /* 6 */
        "toggle = 0\n"                     /* 7 */
        "[overlay]\n"                      /* 8 */
        "position = middle\n"              /* 9: bad */
        "show = sometimes\n"               /* 10: bad */
        "seconds = 99\n";                  /* 11: out of range */
    Settings s;
    char err[1024];

    use_file(L"switch2mouse-test-missing2.ini");
    DeleteFileW(g_ini);
    settings_load(&s, err, sizeof err);
    CHECK(s.overlay == 1 && s.overlay_seconds == 2.0 && s.overlay_pos == 0 && s.toggle_sound == 1);

    use_file(L"switch2mouse-test-overlay.ini");
    write_bytes(text, sizeof text - 1);
    settings_load(&s, err, sizeof err);
    CHECK(s.overlay == 2 && s.overlay_seconds == 3.5 && s.overlay_font == 20 && s.toggle_sound == 0);
    CHECK(!strcmp(OVERLAY_POSITIONS[s.overlay_pos], "top-left"));
    CHECK(strstr(err, "line 9:") && strstr(err, "line 10:") && strstr(err, "line 11:"));
    CHECK(!strstr(err, "line 2:") && !strstr(err, "line 4:") && !strstr(err, "line 7:"));
    DeleteFileW(g_ini);
}

static void test_encodings(void)
{
    static const wchar_t utf16[] = L"\xFEFF[buttons]\r\nB = esc\r\n";
    static const char utf8bom[] = "\xEF\xBB\xBF[mouse]\ncursor_speed=1234\n";
    Settings s;
    char err[1024];

    use_file(L"switch2mouse-test-utf16.ini");
    write_bytes(utf16, sizeof utf16 - sizeof utf16[0]);
    settings_load(&s, err, sizeof err);
    CHECK(err[0] == 0);
    CHECK(bound(&s, "B")->nkeys == 1 && bound(&s, "B")->keys[0] == VK_ESCAPE && count_bound(&s) == 1);
    DeleteFileW(g_ini);

    use_file(L"switch2mouse-test-utf8.ini");
    write_bytes(utf8bom, sizeof utf8bom - 1);
    settings_load(&s, err, sizeof err);
    CHECK(err[0] == 0 && s.speed == 1234 && count_bound(&s) == 5);
    DeleteFileW(g_ini);
}

/* Each button set alone in a unified (0x05) report must come out as exactly that button in the
   0x09 layout, and the stick bytes must move from 11..16 to 6..11. */
static void test_unified_report(void)
{
    for (size_t i = 0; i < sizeof UNIFIED_BUTTONS / sizeof UNIFIED_BUTTONS[0]; i++) {
        UCHAR u[64] = {0}, p[12];
        int others = 0;
        u[0] = REPORT_UNIFIED;
        u[UNIFIED_BUTTONS[i].byte] = UNIFIED_BUTTONS[i].bit;
        unified_to_pro(u, p);
        for (int b = 0; b < NBUTTONS; b++)
            if (BUTTONS[b].code != UNIFIED_BUTTONS[i].btn && pressed(p, BUTTONS[b].code))
                others++;
        CHECK(p[0] == REPORT_PRO && pressed(p, UNIFIED_BUTTONS[i].btn) && others == 0);
    }
    CHECK(sizeof UNIFIED_BUTTONS / sizeof UNIFIED_BUTTONS[0] == (size_t)NBUTTONS);
    {
        UCHAR u[64] = {0}, p[12];
        u[0] = REPORT_UNIFIED;
        for (int k = 0; k < 6; k++)
            u[11 + k] = (UCHAR)(0xA0 + k);
        u[5] = 0x40;
        u[7] = 0x40;
        u[6] = 0x20 | 0x08;
        unified_to_pro(u, p);
        CHECK(memcmp(p + 6, u + 11, 6) == 0);
        CHECK(pressed(p, BTN_R) && pressed(p, BTN_L) && pressed(p, BTN_CAPTURE) && pressed(p, BTN_LSTICK));
        CHECK(!pressed(p, BTN_ZR) && !pressed(p, BTN_ZL) && !pressed(p, BTN_HOME));
    }
}

/* Start at sign-in, pointed at a throwaway key under HKCU\Software\switch2mouse-test, never at the real
   Run key. The key is deleted again afterwards. */
static void test_autostart(void)
{
    static const BYTE disabled[12] = {0x03}, enabled[12] = {0x02};
    wchar_t value[MAX_PATH + 4], exe[MAX_PATH];
    DWORD size = sizeof value;
    size_t n;
    HKEY k;

    g_run_key = L"Software\\switch2mouse-test\\Run";
    g_approved_key = L"Software\\switch2mouse-test\\StartupApproved";
    RegDeleteTreeW(HKEY_CURRENT_USER, L"Software\\switch2mouse-test");
    CHECK(RegCreateKeyExW(HKEY_CURRENT_USER, g_run_key, 0, NULL, 0, KEY_SET_VALUE, NULL, &k, NULL) == ERROR_SUCCESS);
    RegCloseKey(k);

    CHECK(!autostart_get());
    CHECK(autostart_set(0) && !autostart_get()); /* turning off when already off is fine */
    CHECK(autostart_set(1) && autostart_get());

    /* the entry is this exe's path in quotes */
    GetModuleFileNameW(NULL, exe, MAX_PATH);
    n = wcslen(exe);
    CHECK(RegGetValueW(HKEY_CURRENT_USER, g_run_key, RUN_VALUE, RRF_RT_REG_SZ, NULL, value, &size) == ERROR_SUCCESS);
    CHECK(value[0] == L'"' && !wcsncmp(value + 1, exe, n) && !wcscmp(value + 1 + n, L"\""));

    /* switched off in Windows Settings: the Run value stays and StartupApproved marks it */
    CHECK(RegSetKeyValueW(HKEY_CURRENT_USER, g_approved_key, RUN_VALUE, REG_BINARY, disabled, sizeof disabled) ==
          ERROR_SUCCESS);
    CHECK(!autostart_get());
    CHECK(RegSetKeyValueW(HKEY_CURRENT_USER, g_approved_key, RUN_VALUE, REG_BINARY, enabled, sizeof enabled) ==
          ERROR_SUCCESS);
    CHECK(autostart_get());

    /* ticking it in the tray after Windows switched it off turns it on again */
    RegSetKeyValueW(HKEY_CURRENT_USER, g_approved_key, RUN_VALUE, REG_BINARY, disabled, sizeof disabled);
    CHECK(autostart_set(1) && autostart_get());

    CHECK(autostart_set(0) && !autostart_get());
    CHECK(RegGetValueW(HKEY_CURRENT_USER, g_run_key, RUN_VALUE, RRF_RT_ANY, NULL, NULL, NULL) == ERROR_FILE_NOT_FOUND);
    RegDeleteTreeW(HKEY_CURRENT_USER, L"Software\\switch2mouse-test");
}

int main(int argc, char **argv)
{
    if (argc < 2) {
        printf("usage: test_settings <path to switch2mouse.ini>\n");
        return 2;
    }
    GetTempPathW(MAX_PATH, tmpdir);
    test_parse_action();
    test_missing_file();
    test_shipped_file(argv[1]);
    test_bad_file();
    test_encodings();
    test_overlay_and_sound();
    test_unified_report();
    test_autostart();
    printf(fails ? "%d check(s) FAILED\n" : "all checks passed\n", fails);
    return fails != 0;
}
