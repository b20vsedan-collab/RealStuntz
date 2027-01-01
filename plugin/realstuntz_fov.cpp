// RealStuntz's width of first person in vehicles, in any launcher that runs VISE.
// No native sets the game's own view and scripts cannot write memory, so this small VISE plugin does it. The script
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
constexpr double kEase = 0.12;

const vise_host_api_v1 *g_host = nullptr;
uint64_t g_base = 0;
std::atomic<float> g_width{0};      // horizontal degrees at 16:9; 0 leaves the view alone
std::atomic<uint64_t> g_heard{0};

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

// The game's function may take more than the two arguments known here, so every register goes through as it came.
extern "C" { void *realstuntz_original = nullptr; void realstuntz_detour(); }
#ifdef _WIN32
#define HIDDEN ""
#else
#define HIDDEN ".hidden realstuntz_original\n.hidden realstuntz_make_view\n"
#endif
__asm__(".text\n.globl realstuntz_detour\n" HIDDEN ".p2align 4\nrealstuntz_detour:\n"
    "pushq %rax\npushq %rcx\npushq %rdx\npushq %r8\npushq %r9\npushq %r10\npushq %r11\n" // 7 pushes: 16-byte aligned again
    "subq $0x80, %rsp\n"
    "movups %xmm0, 0x20(%rsp)\nmovups %xmm1, 0x30(%rsp)\nmovups %xmm2, 0x40(%rsp)\n"
    "movups %xmm3, 0x50(%rsp)\nmovups %xmm4, 0x60(%rsp)\nmovups %xmm5, 0x70(%rsp)\n"
    "movq %rdx, %rcx\nmovq 0xB8(%rsp), %rdx\ncall realstuntz_make_view\n"
    "movups 0x20(%rsp), %xmm0\nmovups 0x30(%rsp), %xmm1\nmovups 0x40(%rsp), %xmm2\n"
    "movups 0x50(%rsp), %xmm3\nmovups 0x60(%rsp), %xmm4\nmovups 0x70(%rsp), %xmm5\n"
    "addq $0x80, %rsp\n"
    "popq %r11\npopq %r10\npopq %r9\npopq %r8\npopq %rdx\npopq %rcx\npopq %rax\n"
    "jmpq *realstuntz_original(%rip)\n");

namespace {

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
    info->name = view("RealStuntz FOV");
    info->version = view("1.1");
    info->author = view("RealStuntz");
    g_host = host;

    vise_target_image_info_v1 image{};
    image.size = sizeof image;
    if (host->target_image(host->ctx, &image) != VISE_OK || image.coff_timestamp != kStamp) {
        say(VISE_LOG_WARN, "RealStuntz FOV: not game build 1.0.2.1, so first person keeps the game's width");
        return VISE_ERR_NOT_SUPPORTED;
    }
    g_base = image.base_address;

    vise_handle_t handle{};
    vise_hook_desc_v1 hook{};
    hook.size = sizeof hook;
    hook.target_rva = kMakeView;
    hook.detour = reinterpret_cast<void *>(&realstuntz_detour);
    hook.original = &realstuntz_original;
    if (const vise_status_t st = host->register_hook(host->ctx, &hook, &handle); st != VISE_OK) {
        char text[128];
        std::snprintf(text, sizeof text, "RealStuntz FOV: could not reach the view (%s), so first person keeps the game's width", vise_status_name(st));
        say(VISE_LOG_WARN, text);
        return st;
    }
    host->subscribe_event(host->ctx, view("realstuntz.fov"), on_width, nullptr, &handle);
    host->subscribe_event(host->ctx, view("realstuntz.fov.hello"), on_hello, nullptr, &handle);
    say(VISE_LOG_INFO, "RealStuntz FOV 1.1 | ready");
    return VISE_OK;
}

VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1 *)
{
    g_width.store(0);
}
