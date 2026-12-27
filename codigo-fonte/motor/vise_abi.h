// Interface de plugin do VISE (ABI 1.x), so a parte que o Leonida Motor usa.
// Formato descrito em sdk/include/vise.h do VISE - Copyright (c) 2026 letilav0, licenca MIT (veja CREDITOS.txt).
#pragma once
#include <cstddef>
#include <cstdint>

extern "C" {
typedef int32_t vise_status;               // 0 = certo
struct vise_sv { const char* data; size_t len; };
struct vise_handle { uint32_t id, generation; };
typedef void(__cdecl* vise_tick_fn)(void* user, double dt);
typedef void(__cdecl* vise_ui_fn)(void* user);
typedef void(__cdecl* vise_event_fn)(void* user, vise_sv nome, vise_sv json);

struct vise_native_ctx {
    uint32_t size, arg_count, return_count, flags;
    uint64_t args[32];
    uint64_t returns[4];
};
struct vise_target_image {
    uint32_t size, coff_timestamp;
    uint64_t base_address, image_size;
    vise_sv build;
};
struct vise_host {
    uint32_t size;
    uint16_t abi_major, abi_minor;
    void* ctx;
    void(__cdecl* log)(void*, int32_t nivel, vise_sv texto);
    vise_status(__cdecl* register_tick)(void*, vise_tick_fn, void*, vise_handle*);
    vise_status(__cdecl* unregister_tick)(void*, vise_handle);
    vise_status(__cdecl* query_capability)(void*, vise_sv, int32_t*);
    vise_status(__cdecl* register_ui)(void*, vise_sv, vise_ui_fn, void*, vise_handle*);
    vise_status(__cdecl* unregister_ui)(void*, vise_handle);
    // 1.1
    vise_status(__cdecl* invoke_native)(void*, uint64_t, vise_native_ctx*);
    vise_status(__cdecl* invoke_interface)(void*, uint32_t, uint32_t, vise_native_ctx*);
    vise_status(__cdecl* resolve_native_name)(void*, vise_sv, uint64_t*);
    // 1.2
    vise_status(__cdecl* is_menu_open)(void*, int32_t*);
    vise_status(__cdecl* target_image)(void*, vise_target_image*);
    // 1.3
    vise_status(__cdecl* subscribe_event)(void*, vise_sv, vise_event_fn, void*, vise_handle*);
    vise_status(__cdecl* unsubscribe_event)(void*, vise_handle);
    vise_status(__cdecl* emit_event)(void*, vise_sv, vise_sv, uint32_t);
};
struct vise_plugin_info {
    uint32_t size;
    uint16_t abi_major, abi_minor;
    vise_sv name, version, author;
};
}
