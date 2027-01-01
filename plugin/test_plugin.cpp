// Loads the built realstuntz_fov.asi against a made-up game: its image, the camera call and VISE's host table. Windows or Wine.
#include <windows.h>
#include <vise.h>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <map>
#include <string>

static unsigned char *g_image;
static std::map<std::string, vise_event_fn> g_on;
static int g_here, g_fails, g_hooks;
static uint32_t g_stamp = 0x6AF783D4;

using View = long long(void *, float *, double, long long);
static float g_seen;
static void check(const char *what, bool ok) { printf("%s %s (%.2f)\n", ok ? "ok  " : "FAIL", what, g_seen); g_fails += !ok; }
static long long make_view(void *view, float *frame, double x2, long long n) { g_seen = frame[20]; return view == g_image && x2 == 2.5 && n == 77 ? 1234 : 0; }
static void jump(unsigned char *at, void *to) { at[0] = 0xFF; at[1] = 0x25; memset(at + 2, 0, 4); memcpy(at + 6, &to, 8); }
static void call_code(unsigned char *at, unsigned char *to) // sub rsp,40; call to; add rsp,40; ret
{
    const unsigned char a[] = { 0x48, 0x83, 0xEC, 0x28, 0xE8 }, b[] = { 0x48, 0x83, 0xC4, 0x28, 0xC3 };
    memcpy(at, a, 5);
    int rel = int(to - (at + 9));
    memcpy(at + 5, &rel, 4);
    memcpy(at + 9, b, 5);
}

static vise_str_view_t sv(const char *s) { return { s, strlen(s) }; }
static void say(const char *name, const char *payload) { g_on.at(name)(nullptr, sv(name), sv(payload)); }

int main(int, char **argv)
{
    vise_host_api_v1 host{};
    host.size = sizeof host; host.abi_major = 1; host.abi_minor = 11;
    host.log = [](void *, vise_log_level_t, vise_str_view_t m) { printf("log  %.*s\n", int(m.len), m.data); };
    host.target_image = [](void *, vise_target_image_info_v1 *i) { i->coff_timestamp = g_stamp; i->base_address = uint64_t(g_image); return VISE_OK; };
    host.register_hook = [](void *, const vise_hook_desc_v1 *d, vise_handle_t *) {
        g_hooks++;
        if (d->size != sizeof *d || d->target_rva != 0x874E80) return VISE_ERR_INVALID_ARG;
        *d->original = reinterpret_cast<void *>(&make_view);
        jump(g_image + d->target_rva, d->detour);
        return VISE_OK;
    };
    host.subscribe_event = [](void *, vise_str_view_t n, vise_event_fn f, void *, vise_handle_t *) { g_on[std::string(n.data, n.len)] = f; return VISE_OK; };
    host.emit_event = [](void *, vise_str_view_t n, vise_str_view_t, uint32_t) { g_here += std::string(n.data, n.len) == "realstuntz.fov.here"; return VISE_OK; };

    g_image = static_cast<unsigned char *>(VirtualAlloc(nullptr, 0x0A030000, MEM_RESERVE | MEM_COMMIT, PAGE_EXECUTE_READWRITE));
    jump(g_image + 0x874E80, reinterpret_cast<void *>(&make_view));
    unsigned char *main_call = g_image + 0x04A2489B - 9, *other_call = g_image + 0x100000;
    call_code(main_call, g_image + 0x874E80);
    call_code(other_call, g_image + 0x874E80);
    float *own = reinterpret_cast<float *>(g_image + 0x0A02CF90);

    HMODULE dll = LoadLibraryA(argv[1]);
    if (!dll) { printf("FAIL not loaded, %lu\n", GetLastError()); return 1; }
    auto init = reinterpret_cast<vise_plugin_entry_fn>(reinterpret_cast<void *>(GetProcAddress(dll, "vise_plugin_init")));
    auto stop = reinterpret_cast<vise_plugin_shutdown_fn>(reinterpret_cast<void *>(GetProcAddress(dll, "vise_plugin_shutdown")));
    vise_plugin_info_v1 info{}; // all zeroes, as VISE hands it over
    g_stamp = 1;
    check("another game build: refused, nothing hooked", init(&host, &info) == VISE_ERR_NOT_SUPPORTED && !g_hooks);
    g_stamp = 0x6AF783D4; host.abi_minor = 5;
    check("a VISE without hooks: refused", init(&host, &info) == VISE_ERR_ABI_MISMATCH && !g_hooks);
    host.abi_minor = 6;
    check("starts", init(&host, &info) == VISE_OK && g_hooks == 1);
    check("what VISE wants to know about it is filled in", info.size >= sizeof info && info.abi_major == 1 && info.abi_minor <= host.abi_minor
        && info.name.len && info.version.len && info.author.len);
    say("realstuntz.fov.hello", "");
    check("answers the script", g_here == 1);

    // `given`: what the game's copy holds when it gets here, wider than the game's own when a launcher widens too.
    auto frames = [&](unsigned char *from, float title, float given, int ms) {
        *own = title;
        for (int t = 0; t <= ms; t += 10) {
            float frame[32]; for (int i = 0; i < 32; i++) frame[i] = float(i);
            frame[20] = given;
            long long r = reinterpret_cast<View *>(reinterpret_cast<void *>(from))(g_image, frame, 2.5, 77);
            for (int i = 0; i < 32; i++) if (i != 20 && frame[i] != float(i)) r = 0;
            if (r != 1234 || *own != title) { check("arguments and the rest of the frame come through", false); return 0.0f; }
            Sleep(10);
        }
        return g_seen;
    };
    auto across = [](double v) { return 2 * atan(tan(v * 3.14159265 / 360) * 16 / 9) * 360 / 3.14159265 / 2; };
    check("untouched at first", frames(main_call, 43, 43, 50) == 43);
    say("realstuntz.fov", "120");
    check("120 in a normal view is 120 across", fabs(across(frames(main_call, 50, 50, 1000)) - 120) < 0.5);
    say("realstuntz.fov", "120");
    const float bike = frames(main_call, 43, 43, 600);
    check("wider on the bike", bike > 65 && bike < 78);
    say("realstuntz.fov", "120");
    check("the same when a launcher widened it already", fabs(frames(main_call, 43, 71, 300) - bike) < 0.1);
    check("other views are left alone", frames(other_call, 43, 43, 50) == 43);
    say("realstuntz.fov", "120");
    check("zoomed in is left alone", fabs(frames(main_call, 15, 15, 100) - 15) < 0.01);
    for (const char *bad : { "", "null", "\"120\"", "nan", "500", "-5", "1e999" }) say("realstuntz.fov", bad);
    check("nonsense changes nothing", fabs(frames(main_call, 43, 43, 300) - bike) < 0.1);
    say("realstuntz.fov", "80");
    const float narrow = frames(main_call, 43, 43, 1000);
    check("80 is narrower than 120, never than the game's", narrow >= 43 && narrow < bike - 15);
    say("realstuntz.fov", "0");
    check("0 gives it back", fabs(frames(main_call, 43, 43, 1100) - 43) < 0.2);
    say("realstuntz.fov", "120"); frames(main_call, 43, 43, 600);
    check("a script gone quiet gives it back", fabs(frames(main_call, 43, 43, 2400) - 43) < 0.2);
    say("realstuntz.fov", "120"); stop(&host);
    check("stopped", fabs(frames(main_call, 43, 43, 1100) - 43) < 0.2);
    printf(g_fails ? "%d FAILED\n" : "all passed\n", g_fails);
    return g_fails != 0;
}
