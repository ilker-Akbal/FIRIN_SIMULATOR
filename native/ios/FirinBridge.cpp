// Godot loads this static GDExtension on iOS. The host editor only sees
// an empty extension: no StoreKit calls, fake provider or sale controls.
#include <gdextension_interface.h>

#ifdef IOS_ENABLED
#include <godot_cpp/classes/engine.hpp>
#include <godot_cpp/classes/object.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>

#include <mutex>
#include <string>
#include <vector>

using namespace godot;
extern "C" void firin_request(uint64_t generation, const char *json);
extern "C" void firin_stop(uint64_t generation);

namespace {
std::mutex guard;
uint64_t generation = 0;
std::vector<std::string> events;

class FirinStoreBridge : public Object {
    GDCLASS(FirinStoreBridge, Object);

protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("request", "json"), &FirinStoreBridge::request);
        ADD_SIGNAL(MethodInfo("event", PropertyInfo(Variant::STRING, "json")));
    }

public:
    void request(const String &json) {
        firin_request(generation, json.utf8().get_data());
    }
};

FirinStoreBridge *store = nullptr;

void initialize(ModuleInitializationLevel level) {
    if (level != MODULE_INITIALIZATION_LEVEL_SCENE) return;
    GDREGISTER_CLASS(FirinStoreBridge);
    store = memnew(FirinStoreBridge);
    {
        std::lock_guard<std::mutex> lock(guard);
        ++generation;
    }
    Engine::get_singleton()->register_singleton("FirinStore", store);
}

void shutdown(ModuleInitializationLevel level) {
    if (level != MODULE_INITIALIZATION_LEVEL_SCENE) return;
    firin_stop(generation);
    {
        std::lock_guard<std::mutex> lock(guard);
        ++generation;
        events.clear();
    }
    Engine::get_singleton()->unregister_singleton("FirinStore");
    memdelete(store);
    store = nullptr;
}

void pump() {
    if (!store) return;
    std::vector<std::string> pending;
    {
        std::lock_guard<std::mutex> lock(guard);
        pending.swap(events);
    }
    for (const auto &json : pending) {
        store->emit_signal("event", String::utf8(json.c_str()));
    }
}
} // namespace

// Swift and UIKit never touch Godot Objects. Emit only on the engine's frame callback.
extern "C" void firin_emit(uint64_t session, const char *json) {
    std::lock_guard<std::mutex> lock(guard);
    if (generation == session) events.emplace_back(json);
}

extern "C" GDExtensionBool GDE_EXPORT firin_store_init(
    GDExtensionInterfaceGetProcAddress proc, GDExtensionClassLibraryPtr library,
    GDExtensionInitialization *init) {
    GDExtensionBinding::InitObject binding(proc, library, init);
    binding.register_initializer(initialize);
    binding.register_terminator(shutdown);
    binding.register_frame_callback(pump);
    binding.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
    return binding.init();
}
#else
extern "C" GDExtensionBool firin_store_init(
    GDExtensionInterfaceGetProcAddress, GDExtensionClassLibraryPtr,
    GDExtensionInitialization *init) {
    init->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
    init->userdata = nullptr;
    init->initialize = init->deinitialize = [](void *, GDExtensionInitializationLevel) {};
    return true;
}
#endif
