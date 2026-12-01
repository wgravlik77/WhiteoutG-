#include "gdextension_interface.h"
#include "whiteout.hpp"

#include <cstddef>
#include <string>

namespace {
template <typename Function>
Function load(GDExtensionInterfaceGetProcAddress lookup, const char *name) {
    return reinterpret_cast<Function>(lookup(name));
}

// Both built-in strings are pointer-sized in the official 64-bit Godot build.
struct alignas(void *) GodotString { std::byte storage[sizeof(void *)]; };

GDExtensionClassLibraryPtr library;
GDExtensionInterfaceClassdbConstructObject2 construct_object;
GDExtensionInterfaceObjectSetInstance set_instance;
GDExtensionInterfaceClassdbRegisterExtensionClass4 register_class;
GDExtensionInterfaceClassdbRegisterExtensionClassMethod register_method;
GDExtensionInterfaceClassdbUnregisterExtensionClass unregister_class;
GDExtensionInterfaceStringNameNewWithUtf8Chars make_name;
GDExtensionInterfaceStringNewWithUtf8Chars make_string;
GDExtensionInterfaceStringToUtf8Chars read_string;
GDExtensionInterfaceVariantGetType variant_type;
GDExtensionInterfaceVariantDestroy destroy_variant;
GDExtensionVariantFromTypeConstructorFunc string_to_variant;
GDExtensionTypeFromVariantConstructorFunc variant_to_string;
GDExtensionPtrDestructor destroy_string;
GDExtensionPtrDestructor destroy_name;
GodotString class_name;
GodotString parent_name;

GDExtensionObjectPtr create(void *, GDExtensionBool) {
    auto *object = construct_object(&parent_name);
    set_instance(object, &class_name, new Whiteout);
    return object;
}

void release(void *, GDExtensionClassInstancePtr instance) {
    delete static_cast<Whiteout *>(instance);
}

std::string run(GDExtensionClassInstancePtr instance, GDExtensionConstStringPtr command) {
    const auto length = read_string(command, nullptr, 0);
    if (length < 0 || length > 4096) {
        return {};
    }
    std::string value(static_cast<std::size_t>(length), '\0');
    read_string(command, value.data(), length);
    return static_cast<Whiteout *>(instance)->exchange(value);
}

void call(void *, GDExtensionClassInstancePtr instance, const GDExtensionConstVariantPtr *args,
          GDExtensionInt count, GDExtensionVariantPtr result, GDExtensionCallError *error) {
    if (count != 1) {
        error->error = count == 0 ? GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;
        error->expected = 1;
        return;
    }
    if (variant_type(args[0]) != GDEXTENSION_VARIANT_TYPE_STRING) {
        error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
        error->argument = 0;
        error->expected = GDEXTENSION_VARIANT_TYPE_STRING;
        return;
    }
    GodotString input;
    variant_to_string(&input, const_cast<void *>(args[0]));
    const std::string reply = run(instance, &input);
    destroy_string(&input);
    GodotString output;
    make_string(&output, reply.c_str());
    destroy_variant(result);
    string_to_variant(result, &output);
    destroy_string(&output);
    error->error = GDEXTENSION_CALL_OK;
}

void ptrcall(void *, GDExtensionClassInstancePtr instance, const GDExtensionConstTypePtr *args,
             GDExtensionTypePtr result) {
    const std::string reply = run(instance, args[0]);
    destroy_string(result);
    make_string(result, reply.c_str());
}

void initialize(void *, GDExtensionInitializationLevel level) {
    if (level != GDEXTENSION_INITIALIZATION_SCENE) {
        return;
    }
    make_name(&class_name, "WhiteoutRules");
    make_name(&parent_name, "RefCounted");
    GDExtensionClassCreationInfo4 creation{};
    creation.is_exposed = true;
    creation.create_instance_func = create;
    creation.free_instance_func = release;
    register_class(library, &class_name, &parent_name, &creation);

    GodotString empty_name, method_name, arg_name, hint;
    make_name(&empty_name, "");
    make_name(&method_name, "exchange");
    make_name(&arg_name, "command");
    make_string(&hint, "");
    GDExtensionPropertyInfo output{GDEXTENSION_VARIANT_TYPE_STRING, &empty_name, &empty_name, 0, &hint, 6};
    GDExtensionPropertyInfo input = output;
    input.name = &arg_name;
    GDExtensionClassMethodArgumentMetadata metadata = GDEXTENSION_METHOD_ARGUMENT_METADATA_NONE;
    GDExtensionClassMethodInfo method{};
    method.name = &method_name;
    method.call_func = call;
    method.ptrcall_func = ptrcall;
    method.method_flags = GDEXTENSION_METHOD_FLAG_NORMAL;
    method.has_return_value = true;
    method.return_value_info = &output;
    method.argument_count = 1;
    method.arguments_info = &input;
    method.arguments_metadata = &metadata;
    register_method(library, &class_name, &method);
    destroy_string(&hint);
    destroy_name(&arg_name);
    destroy_name(&method_name);
    destroy_name(&empty_name);
}

void deinitialize(void *, GDExtensionInitializationLevel level) {
    if (level == GDEXTENSION_INITIALIZATION_SCENE) {
        unregister_class(library, &class_name);
        destroy_name(&class_name);
        destroy_name(&parent_name);
    }
}
}

#if defined(_WIN32)
#define WHITEOUT_EXPORT __declspec(dllexport)
#else
#define WHITEOUT_EXPORT __attribute__((visibility("default")))
#endif

extern "C" WHITEOUT_EXPORT GDExtensionBool whiteout_init(
    GDExtensionInterfaceGetProcAddress lookup, GDExtensionClassLibraryPtr token,
    GDExtensionInitialization *initialization) {
    library = token;
    construct_object = load<GDExtensionInterfaceClassdbConstructObject2>(lookup, "classdb_construct_object2");
    set_instance = load<GDExtensionInterfaceObjectSetInstance>(lookup, "object_set_instance");
    register_class = load<GDExtensionInterfaceClassdbRegisterExtensionClass4>(lookup, "classdb_register_extension_class4");
    register_method = load<GDExtensionInterfaceClassdbRegisterExtensionClassMethod>(lookup, "classdb_register_extension_class_method");
    unregister_class = load<GDExtensionInterfaceClassdbUnregisterExtensionClass>(lookup, "classdb_unregister_extension_class");
    make_string = load<GDExtensionInterfaceStringNewWithUtf8Chars>(lookup, "string_new_with_utf8_chars");
    make_name = load<GDExtensionInterfaceStringNameNewWithUtf8Chars>(lookup, "string_name_new_with_utf8_chars");
    read_string = load<GDExtensionInterfaceStringToUtf8Chars>(lookup, "string_to_utf8_chars");
    variant_type = load<GDExtensionInterfaceVariantGetType>(lookup, "variant_get_type");
    destroy_variant = load<GDExtensionInterfaceVariantDestroy>(lookup, "variant_destroy");
    const auto from_type = load<GDExtensionInterfaceGetVariantFromTypeConstructor>(lookup, "get_variant_from_type_constructor");
    const auto to_type = load<GDExtensionInterfaceGetVariantToTypeConstructor>(lookup, "get_variant_to_type_constructor");
    const auto destructor = load<GDExtensionInterfaceVariantGetPtrDestructor>(lookup, "variant_get_ptr_destructor");
    string_to_variant = from_type(GDEXTENSION_VARIANT_TYPE_STRING);
    variant_to_string = to_type(GDEXTENSION_VARIANT_TYPE_STRING);
    destroy_string = destructor(GDEXTENSION_VARIANT_TYPE_STRING);
    destroy_name = destructor(GDEXTENSION_VARIANT_TYPE_STRING_NAME);
    initialization->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
    initialization->initialize = initialize;
    initialization->deinitialize = deinitialize;
    return true;
}
