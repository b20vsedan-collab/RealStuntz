// What RealStuntz needs and scripts cannot do, in any launcher that runs VISE: the width of first person in vehicles, and the clutch.
// The clutch: while the script says it is held (event "realstuntz.clutch", ten times a second), that of the vehicle the player is on is
// open: the engine revs with the gas and nothing of it reaches the wheel. Quiet for a moment, and the game closes it in its own time.
// The pad: on 0.10.0 the game's own native for shaking it was not felt at all, so while the script asks (event "realstuntz.rumble", 0 to 100) the
// motors are run from here: PlayStation pads on a cable by their own report, everything else Windows knows as an XInput pad. Only the motors, and
// off again a third of a second after the script goes quiet.
// The width: no native sets the game's own view and scripts cannot write memory, so this small VISE plugin does it. The script
// (scripts/realstuntz.luau) says how wide, twice a second and on every change, with the event "realstuntz.fov"; when it goes
// quiet the view goes back by itself. Nothing else is changed. Game build 1.0.2.1 only: on another it does nothing.
#include <vise.h>
#include <atomic>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>

#ifdef _WIN32
#include <windows.h>
#include <setupapi.h>
extern "C" {
#include <hidsdi.h>
}
#define GAME_CALL
static uint64_t now_ms() { return GetTickCount64(); }
#else // the offline test: the game's calling convention on Linux, and a clock the test turns
#define GAME_CALL __attribute__((ms_abi))
uint64_t test_ms = 1000;
static uint64_t now_ms() { return test_ms; }
#endif

namespace {

// Offsets from the image base in 1.0.2.1, and that build's stamp.
constexpr uint32_t kStamp = 0x6AF783D4;
constexpr uint64_t kMakeView = 0x00874E80;    // (view, camera frame): called for the picture of the world, and for others
constexpr uint64_t kMainReturn = 0x04A2489B;  // where the call for the main picture returns to
constexpr uint64_t kCameraFov = 0x0A02CF90;   // the game's own vertical degrees for it (GET_FINAL_RENDERED_CAM_FOV reads this)
constexpr size_t kFrameFov = 0x50;            // the same in the camera frame, which is a copy

constexpr uint64_t kQuietMs = 1500;

// The game's step of a vehicle's engine calls this with the gearbox, after the clutch has been worked out: the torque that goes through it.
constexpr uint64_t kTorque = 0x05199B70;
// In the gearbox: whose it is; how far the clutch is closed (pedal, plates, where they are going), and whether it slips.
constexpr size_t kClosed[] = { 0x54, 0x58, 0x60 };
constexpr size_t kSlips = 0x6C;
// The player, and how to get from a ped to the vehicle it is on: a table of parts per ped.
constexpr uint64_t kPlayer = 0x0AB56E38, kPartCount = 0x0ABBEECC, kPartMap = 0x0ABBEED8, kPartPools = 0x0ABBEEE8;
constexpr size_t kType = 0x30, kHandle = 0x9C, kVehiclePart = 0x47, kPartFlags = 0x10, kPartVehicle = 0x898;
constexpr uint64_t kClutchQuietMs = 400;
constexpr double kEase = 0.12;

const vise_host_api_v1 *g_host = nullptr;
uint64_t g_base = 0;
std::atomic<float> g_width{0};      // horizontal degrees at 16:9; 0 leaves the view alone
std::atomic<uint64_t> g_heard{0};

std::atomic<uint64_t> g_clutch{0};  // until when it is held, 0: it is not
std::atomic<bool> g_told{false};
// For vise.log: what moved in the gearbox while the clutch was held, so that a ride shows whether the engine turned up. The first few times only.
constexpr size_t kSeenFrom = 0x50, kSeen = 38; // floats from +0x50 to +0xE8, which the game's own step reads
struct Seen { float low, high; } g_seen[kSeen];
std::atomic<int> g_steps{0}, g_reports{0};

vise_str_view_t view(const char *s) { vise_str_view_t v{}; v.data = s; v.len = std::strlen(s); return v; }
void say(vise_log_level_t level, const char *text) { g_host->log(g_host->ctx, level, view(text)); }

double rad(double d) { return d * 3.14159265358979323846 / 180; }

// The same scale as the SqueeGTA and larp launchers' option: the number is exact for a view of 50 vertical degrees, others get
// wider by as much, less the more the game has zoomed in, and never narrower than the game's.
double widened(double fov, double width)
{
    const double factor = std::tan(rad(width) / 2) * 9 / 16 / std::tan(rad(50) / 2);
    const double share = std::fmin(1, std::fmax(0, (fov - 20) / 30));
    if (!(factor > 1) || share <= 0) return fov;
    const double wide = 2 * std::atan(std::tan(rad(fov) / 2) * (1 + (factor - 1) * share)) * 180 / 3.14159265358979323846;
    return std::fmin(wide, 130);
}

struct Ease { double share = 0, width = 0; uint64_t at = 0; } g_ease; // only the thread that makes the main picture

} // namespace

// What a PlayStation pad on a cable is sent to run its motors: the big one from low on, the small one joins towards the top.
extern "C"
#ifdef _WIN32
__declspec(dllexport)
#endif
void realstuntz_pad_report(unsigned char *report, bool sense, int level)
{
    const unsigned char big = static_cast<unsigned char>(level * 255 / 100), small_ = static_cast<unsigned char>(level * level * 255 / 10000);
    if (sense) { report[0] = 0x02; report[1] = 0x03; report[3] = small_; report[4] = big; }
    else { report[0] = 0x05; report[1] = 0x01; report[4] = small_; report[5] = big; }
}

// Before the view is made. `ret` tells the main picture from the others.
extern "C" GAME_CALL void realstuntz_make_view(unsigned char *frame, uint64_t ret)
{
    if (!frame || ret != g_base + kMainReturn) return;
    const uint64_t t = now_ms();
    const double width = t - g_heard.load(std::memory_order_acquire) <= kQuietMs ? g_width.load(std::memory_order_relaxed) : 0;
    const double dt = g_ease.at ? std::fmin(0.25, (t - g_ease.at) / 1000.0) : 0.016;
    g_ease.at = t;
    const double part = 1 - std::exp(-dt / kEase);
    if (width > 0) g_ease.width += (width - g_ease.width) * (g_ease.share < 0.01 ? 1 : part);
    g_ease.share += ((width > 0 ? 1 : 0) - g_ease.share) * part;
    if (width <= 0 && g_ease.share < 0.002) { g_ease.share = 0; return; }

    float given, own;
    std::memcpy(&given, frame + kFrameFov, 4);
    std::memcpy(&own, reinterpret_cast<const void *>(g_base + kCameraFov), 4);
    if (!(given >= 1 && given <= 130 && own >= 1 && own <= 130)) return;
    // From the game's own number, not from the given one: a launcher may have widened that already.
    const float made = static_cast<float>(given + (widened(own, g_ease.width) - given) * g_ease.share);
    std::memcpy(frame + kFrameFov, &made, 4);
}

namespace {

template <class T> T at(uint64_t place) { T v; std::memcpy(&v, reinterpret_cast<const void *>(place), sizeof v); return v; }
bool sane(uint64_t p, uint64_t align = 3) { return p >= 0x10000 && !(p >> 47) && !(p & align); }

// The vehicle the player is on, or 0. The script only asks while the player drives it.
uint64_t my_vehicle()
{
    const uint64_t ped = at<uint64_t>(g_base + kPlayer);
    if (!sane(ped) || at<uint8_t>(ped + kType) != 3) return 0;
    const uint32_t handle = at<uint32_t>(ped + kHandle), n = handle & 0x1FFFF, count = at<uint32_t>(g_base + kPartCount);
    const uint64_t map = at<uint64_t>(g_base + kPartMap), pools = at<uint64_t>(g_base + kPartPools);
    if ((handle & 0x3E0000) != 0x60000 || n == 0x1FFFF || count <= kVehiclePart || count > 512 || !sane(map, 1) || !sane(pools)) return 0;
    const uint16_t slot = at<uint16_t>(map + 2 * (uint64_t(n) * count + kVehiclePart));
    const uint64_t pool = at<uint64_t>(pools + kVehiclePart * 16), size = at<uint64_t>(pools + kVehiclePart * 16 + 8);
    if (slot == 0xFFFF || !sane(pool) || size < kPartVehicle + 8 || size > 0x40000) return 0;
    const uint64_t part = pool + slot * size;
    if (!sane(part) || !(at<uint32_t>(part + kPartFlags) & 0x20)) return 0;
    const uint64_t v = at<uint64_t>(part + kPartVehicle);
    return sane(v) && at<uint8_t>(v + kType) == 2 ? v : 0;
}

} // namespace

// Every vehicle's step comes through here: one look at the clock while no clutch is held.
extern "C" GAME_CALL void realstuntz_torque(unsigned char *gears, uint64_t)
{
    const uint64_t until = g_clutch.load(std::memory_order_acquire);
    if (!until || now_ms() > until || !gears) return;
    const uint64_t of = at<uint64_t>(reinterpret_cast<uint64_t>(gears));
    if (!of || of != my_vehicle()) return;
    for (const size_t place : kClosed) std::memset(gears + place, 0, 4);
    const bool first = g_steps.load(std::memory_order_relaxed) == 0;
    for (size_t n = 0; n < kSeen; ++n) {
        const float v = at<float>(reinterpret_cast<uint64_t>(gears) + kSeenFrom + 4 * n);
        if (first) g_seen[n] = { v, v };
        else if (v < g_seen[n].low) g_seen[n].low = v;
        else if (v > g_seen[n].high) g_seen[n].high = v;
    }
    g_steps.fetch_add(1, std::memory_order_release);
    gears[kSlips] = 1;
    if (!g_told.exchange(true)) say(VISE_LOG_INFO, "RealStuntz plugin: the clutch is open");
}

// The game's functions may take more than the arguments known here, so every register goes through as it came.
extern "C" { void *realstuntz_original = nullptr; void realstuntz_detour(); void *realstuntz_torque_original = nullptr; void realstuntz_torque_detour(); }
#ifdef _WIN32
#define HIDDEN ""
#else
#define HIDDEN ".hidden realstuntz_original\n.hidden realstuntz_make_view\n.hidden realstuntz_torque_original\n.hidden realstuntz_torque\n"
#endif
// (`first`: what the function of ours gets as its first argument; its second is where the call returns to.)
#define DETOUR(name, ours, original, first) ".globl " name "\n.p2align 4\n" name ":\n" \
    "pushq %rax\npushq %rcx\npushq %rdx\npushq %r8\npushq %r9\npushq %r10\npushq %r11\n" /* 7 pushes: 16-byte aligned again */ \
    "subq $0x80, %rsp\n" \
    "movups %xmm0, 0x20(%rsp)\nmovups %xmm1, 0x30(%rsp)\nmovups %xmm2, 0x40(%rsp)\n" \
    "movups %xmm3, 0x50(%rsp)\nmovups %xmm4, 0x60(%rsp)\nmovups %xmm5, 0x70(%rsp)\n" \
    first "movq 0xB8(%rsp), %rdx\ncall " ours "\n" \
    "movups 0x20(%rsp), %xmm0\nmovups 0x30(%rsp), %xmm1\nmovups 0x40(%rsp), %xmm2\n" \
    "movups 0x50(%rsp), %xmm3\nmovups 0x60(%rsp), %xmm4\nmovups 0x70(%rsp), %xmm5\n" \
    "addq $0x80, %rsp\n" \
    "popq %r11\npopq %r10\npopq %r9\npopq %r8\npopq %rdx\npopq %rcx\npopq %rax\n" \
    "jmpq *" original "(%rip)\n"
__asm__(".text\n" HIDDEN
    DETOUR("realstuntz_detour", "realstuntz_make_view", "realstuntz_original", "movq %rdx, %rcx\n")
    DETOUR("realstuntz_torque_detour", "realstuntz_torque", "realstuntz_torque_original", ""));

namespace {

// ---- The pad. All of it happens on a thread of its own: a pad that answers slowly must not hold up a picture. ----
std::atomic<int> g_rumble{0};           // 0 to 100
std::atomic<uint64_t> g_rumble_until{0};
constexpr uint64_t kRumbleQuietMs = 350;
std::atomic<int> g_pads{-1};            // how many it can shake, -1: not looked yet
#ifdef _WIN32
HANDLE g_wake = nullptr, g_thread = nullptr;
std::atomic<bool> g_stop{false};

struct XVibration { WORD low, high; };
using XSetState = DWORD(WINAPI *)(DWORD, XVibration *);
struct Pad { HANDLE file; HANDLE done; bool sense; DWORD length; };

bool send(Pad &p, int level)
{
    unsigned char report[64] = {};
    realstuntz_pad_report(report, p.sense, level);
    OVERLAPPED o{};
    o.hEvent = p.done;
    DWORD wrote = 0;
    if (WriteFile(p.file, report, p.length, &wrote, &o)) return true;
    if (GetLastError() != ERROR_IO_PENDING) return false;
    if (WaitForSingleObject(p.done, 100) != WAIT_OBJECT_0) CancelIoEx(p.file, &o);
    return GetOverlappedResult(p.file, &o, &wrote, TRUE) != 0;
}
// PlayStation pads on a cable. (Over Bluetooth the report would switch how the pad talks to everybody else, so that is left to the game's native.)
int find_sony(Pad *out, int most)
{
    GUID hid;
    HidD_GetHidGuid(&hid);
    HDEVINFO list = SetupDiGetClassDevsW(&hid, nullptr, nullptr, DIGCF_PRESENT | DIGCF_DEVICEINTERFACE);
    if (list == INVALID_HANDLE_VALUE) return 0;
    int found = 0;
    SP_DEVICE_INTERFACE_DATA one{};
    one.cbSize = sizeof one;
    for (DWORD n = 0; found < most && SetupDiEnumDeviceInterfaces(list, nullptr, &hid, n, &one); ++n) {
        alignas(8) unsigned char room[2048];
        auto *detail = reinterpret_cast<SP_DEVICE_INTERFACE_DETAIL_DATA_W *>(room);
        detail->cbSize = sizeof *detail;
        if (!SetupDiGetDeviceInterfaceDetailW(list, &one, detail, sizeof room, nullptr, nullptr)) continue;
        // (Only these are opened at all: nobody else's keyboard or mouse.)
        CharLowerW(detail->DevicePath);
        if (!wcsstr(detail->DevicePath, L"vid_054c")) continue;
        HANDLE file = CreateFileW(detail->DevicePath, GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr, OPEN_EXISTING, FILE_FLAG_OVERLAPPED, nullptr);
        if (file == INVALID_HANDLE_VALUE) continue;
        HIDD_ATTRIBUTES is{};
        is.Size = sizeof is;
        PHIDP_PREPARSED_DATA data = nullptr;
        HIDP_CAPS caps{};
        const bool known = HidD_GetAttributes(file, &is) && is.VendorID == 0x054C && HidD_GetPreparsedData(file, &data) && HidP_GetCaps(data, &caps) == HIDP_STATUS_SUCCESS;
        if (data) HidD_FreePreparsedData(data);
        const WORD id = is.ProductID;
        const bool four = id == 0x05C4 || id == 0x09CC || id == 0x0BA0, sense = id == 0x0CE6 || id == 0x0DF2;
        HANDLE done = nullptr;
        if (known && (four || sense) && caps.UsagePage == 1 && caps.OutputReportByteLength >= 32 && caps.OutputReportByteLength <= 64) done = CreateEventW(nullptr, TRUE, FALSE, nullptr);
        if (!done) { CloseHandle(file); continue; }
        out[found++] = { file, done, sense, caps.OutputReportByteLength };
    }
    SetupDiDestroyDeviceInfoList(list);
    return found;
}
DWORD WINAPI pad_thread(void *)
{
    HMODULE lib = LoadLibraryExW(L"xinput1_4.dll", nullptr, LOAD_LIBRARY_SEARCH_SYSTEM32);
    const auto shake = lib ? reinterpret_cast<XSetState>(reinterpret_cast<void *>(GetProcAddress(lib, "XInputSetState"))) : nullptr;
    Pad sony[4];
    int count = 0, sent = 0;
    bool x[4] = {};
    uint64_t looked = 0, wrote = 0;
    while (!g_stop.load()) {
        const uint64_t t = now_ms();
        const int want = t < g_rumble_until.load(std::memory_order_acquire) ? g_rumble.load(std::memory_order_relaxed) : 0;
        // Looking takes a while, so only now and then, and not while it shakes.
        if (!looked || (want == 0 && sent == 0 && t - looked > 5000)) {
            looked = t;
            for (int n = 0; n < count; ++n) { CloseHandle(sony[n].file); CloseHandle(sony[n].done); }
            count = find_sony(sony, 4);
            int all = count;
            XVibration still{};
            for (DWORD n = 0; n < 4; ++n) all += x[n] = shake && shake(n, &still) == ERROR_SUCCESS;
            g_pads.store(all);
        }
        // (Said again now and then: whoever else talks to the pad may have stopped it.)
        if (want != sent || (want > 0 && t - wrote > 120)) {
            bool lost = false;
            for (int n = 0; n < count; ++n) lost |= !send(sony[n], want);
            XVibration v{ static_cast<WORD>(want * 655), static_cast<WORD>(want * want / 100 * 655) };
            for (DWORD n = 0; n < 4; ++n) if (x[n]) lost |= shake(n, &v) != ERROR_SUCCESS;
            sent = want; wrote = t;
            if (lost && want == 0) looked = 0; // (unplugged: looks again)
        }
        WaitForSingleObject(g_wake, want > 0 || sent > 0 ? 20 : INFINITE);
    }
    for (int n = 0; n < count; ++n) { if (sent) send(sony[n], 0); CloseHandle(sony[n].file); CloseHandle(sony[n].done); }
    XVibration still{};
    for (DWORD n = 0; n < 4; ++n) if (x[n] && sent) shake(n, &still);
    if (lib) FreeLibrary(lib);
    return 0;
}
void wake_pad()
{
    if (!g_wake) g_wake = CreateEventW(nullptr, FALSE, FALSE, nullptr);
    if (g_wake && !g_thread) { g_stop.store(false); g_thread = CreateThread(nullptr, 0, pad_thread, nullptr, 0, nullptr); }
    if (g_wake) SetEvent(g_wake);
}
void stop_pad()
{
    g_stop.store(true);
    if (g_wake) SetEvent(g_wake);
    if (g_thread) { WaitForSingleObject(g_thread, 3000); CloseHandle(g_thread); g_thread = nullptr; }
    if (g_wake) { CloseHandle(g_wake); g_wake = nullptr; }
    g_pads.store(-1);
}
#else
void wake_pad() {}
void stop_pad() {}
#endif
int g_pads_said = -1;
// How hard, 0 to 100. The answer is how many pads it reaches: with none the script uses the game's own native.
void VISE_CALL on_rumble(void *, vise_str_view_t, vise_str_view_t payload)
{
    char text[32] = {};
    if (payload.len == 0 || payload.len >= sizeof text) return;
    std::memcpy(text, payload.data, payload.len);
    char *end = nullptr;
    const double level = std::strtod(text, &end);
    if (end == text || !(level >= 0 && level <= 100)) return;
    g_rumble.store(static_cast<int>(level), std::memory_order_relaxed);
    g_rumble_until.store(level > 0 ? now_ms() + kRumbleQuietMs : 0, std::memory_order_release);
    wake_pad();
    const int pads = g_pads.load();
    if (pads < 0) return;
    char say_[64];
    if (pads != g_pads_said) { g_pads_said = pads; std::snprintf(say_, sizeof say_, "RealStuntz plugin: it can shake %d pad%s", pads, pads == 1 ? "" : "s"); say(VISE_LOG_INFO, say_); }
    std::snprintf(say_, sizeof say_, "%d", pads);
    g_host->emit_event(g_host->ctx, view("realstuntz.rumble.here"), view(say_), VISE_EVENT_EMIT_DEFERRED | VISE_EVENT_EMIT_EXCLUDE_SELF);
}

// The payload is a bare number. Answering lets the script's page know that the plugin is there.
void VISE_CALL on_width(void *, vise_str_view_t, vise_str_view_t payload)
{
    char text[32] = {};
    if (payload.len == 0 || payload.len >= sizeof text) return;
    std::memcpy(text, payload.data, payload.len);
    char *end = nullptr;
    const float width = std::strtof(text, &end);
    if (end == text || !(width == 0 || (width >= 60 && width <= 130))) return;
    g_width.store(width, std::memory_order_relaxed);
    g_heard.store(now_ms(), std::memory_order_release);
}
void VISE_CALL on_clutch(void *, vise_str_view_t, vise_str_view_t payload)
{
    const bool held = payload.len >= 1 && payload.len < 8 && payload.data[0] == '1' && (payload.len == 1 || payload.data[1] == '.'); // (1 or 1.0)
    const uint64_t was = g_clutch.exchange(held ? now_ms() + kClutchQuietMs : 0, std::memory_order_acq_rel);
    if (held && !was) { g_steps.store(0); g_host->emit_event(g_host->ctx, view("realstuntz.clutch.here"), view("1"), VISE_EVENT_EMIT_DEFERRED | VISE_EVENT_EMIT_EXCLUDE_SELF); }
    if (held || !was || g_reports.fetch_add(1) >= 12) return;
    char text[700];
    int len = std::snprintf(text, sizeof text, "RealStuntz plugin: clutch held for %d steps of the engine;", g_steps.load(std::memory_order_acquire));
    for (size_t n = 0; n < kSeen && len < 640 && g_steps.load() > 0; ++n) {
        const Seen s = g_seen[n];
        if (std::isfinite(s.low) && std::isfinite(s.high) && std::fabs(s.low) < 1e6f && std::fabs(s.high) < 1e6f && s.high - s.low > 0.02f)
            len += std::snprintf(text + len, sizeof text - len, " +%x %.2f..%.2f", static_cast<unsigned>(kSeenFrom + 4 * n), s.low, s.high);
    }
    say(VISE_LOG_INFO, text);
}
void VISE_CALL on_clutch_hello(void *, vise_str_view_t, vise_str_view_t)
{
    g_host->emit_event(g_host->ctx, view("realstuntz.clutch.here"), view("1"), VISE_EVENT_EMIT_DEFERRED | VISE_EVENT_EMIT_EXCLUDE_SELF);
}
void VISE_CALL on_hello(void *, vise_str_view_t, vise_str_view_t)
{
    g_host->emit_event(g_host->ctx, view("realstuntz.fov.here"), view("1"), VISE_EVENT_EMIT_DEFERRED | VISE_EVENT_EMIT_EXCLUDE_SELF);
}

} // namespace

VISE_PLUGIN_ENTRY(const vise_host_api_v1 *host, vise_plugin_info_v1 *info)
{
    // Hooks came with ABI 1.6; anything newer is not needed.
    if (!host || !info || host->abi_major != VISE_ABI_MAJOR || host->abi_minor < 6 ||
        host->size < offsetof(vise_host_api_v1, register_hook) + sizeof(host->register_hook))
        return VISE_ERR_ABI_MISMATCH;
    info->size = sizeof *info; // it comes in as zeroes, and VISE unloads a plugin that leaves it so
    info->abi_major = VISE_ABI_MAJOR;
    info->abi_minor = 6;
    info->name = view("RealStuntz");
    info->version = view("1.4");
    info->author = view("RealStuntz");
    g_host = host;

    vise_target_image_info_v1 image{};
    image.size = sizeof image;
    if (host->target_image(host->ctx, &image) != VISE_OK || image.coff_timestamp != kStamp) {
        say(VISE_LOG_WARN, "RealStuntz FOV: not game build 1.0.2.1, so first person keeps the game's width and the clutch has no sound");
        return VISE_ERR_NOT_SUPPORTED;
    }
    g_base = image.base_address;

    vise_handle_t handle{};
    vise_hook_desc_v1 hook{};
    hook.size = sizeof hook;
    hook.target_rva = kMakeView;
    hook.detour = reinterpret_cast<void *>(&realstuntz_detour);
    hook.original = &realstuntz_original;
    // The two have nothing to do with each other: one that cannot be reached leaves the other.
    const vise_status_t seen = host->register_hook(host->ctx, &hook, &handle);
    if (seen == VISE_OK) {
        host->subscribe_event(host->ctx, view("realstuntz.fov"), on_width, nullptr, &handle);
        host->subscribe_event(host->ctx, view("realstuntz.fov.hello"), on_hello, nullptr, &handle);
    }
    vise_hook_desc_v1 torque{};
    torque.size = sizeof torque;
    torque.target_rva = kTorque;
    torque.detour = reinterpret_cast<void *>(&realstuntz_torque_detour);
    torque.original = &realstuntz_torque_original;
    const vise_status_t clutch = host->register_hook(host->ctx, &torque, &handle);
    if (clutch == VISE_OK) {
        host->subscribe_event(host->ctx, view("realstuntz.clutch"), on_clutch, nullptr, &handle);
        host->subscribe_event(host->ctx, view("realstuntz.clutch.hello"), on_clutch_hello, nullptr, &handle);
    }
    host->subscribe_event(host->ctx, view("realstuntz.rumble"), on_rumble, nullptr, &handle);
    char text[160];
    std::snprintf(text, sizeof text, "RealStuntz plugin 1.4 | first person FOV: %s, clutch: %s", seen == VISE_OK ? "ready" : vise_status_name(seen),
        clutch == VISE_OK ? "ready" : vise_status_name(clutch));
    say(seen == VISE_OK && clutch == VISE_OK ? VISE_LOG_INFO : VISE_LOG_WARN, text);
    if (seen != VISE_OK && clutch != VISE_OK) return seen;
    return VISE_OK;
}

VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1 *)
{
    g_width.store(0);
    g_clutch.store(0);
    stop_pad();
}
