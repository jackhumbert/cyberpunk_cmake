#pragma once

#include <RED4ext/RED4ext.hpp>
#include <functional>
#include <iostream>
#include <map>
#include <string>
#ifdef SPDLOG_COMPILED_LIB
  #include <spdlog/spdlog.h>
#endif

/* needs this code to actually do things:
 
    ModModuleFactory::GetInstance().Load(aSdk, aHandle);
    ModModuleFactory::GetInstance().Unload(aSdk, aHandle);

*/

struct ModModule {
  virtual void Load(const RED4ext::Sdk *aSdk, RED4ext::PluginHandle aHandle){};
  virtual void RegisterTypes(){};
  virtual void PostRegisterTypes(){};
  virtual void Unload(const RED4ext::Sdk *aSdk, RED4ext::PluginHandle aHandle){};
};

class IModModuleHook : ModModule {
public:
  std::string m_name;
  uintptr_t m_address;
  void *m_hook;
  void **m_original;
  bool m_attached = false;

  // A refused hook (wrong address after a game patch, or already hooked) stays refused, so retrying forever
  // froze the game at startup: give up after a few tries and log it instead.
  static constexpr int AttachAttempts = 3;

  virtual void Load(const RED4ext::Sdk *aSdk, RED4ext::PluginHandle aHandle) override {
    #ifdef SPDLOG_COMPILED_LIB
      spdlog::info("Attaching {} at 0x{:X}", m_name, m_address);
    #endif
    for (int attempt = 0; attempt < AttachAttempts && !m_attached; attempt++) {
      m_attached = aSdk->hooking->Attach(aHandle, RED4EXT_OFFSET_TO_ADDR(this->m_address), this->m_hook, this->m_original);
    }
    if (!m_attached) {
      #ifdef SPDLOG_COMPILED_LIB
        spdlog::error("Could not attach {} at 0x{:X}", m_name, m_address);
      #else
        aSdk->logger->ErrorF(aHandle, "Could not attach %s at 0x%llX", m_name.c_str(), static_cast<unsigned long long>(m_address));
      #endif
    }
  };

  virtual void Unload(const RED4ext::Sdk *aSdk, RED4ext::PluginHandle aHandle) override {
    if (m_attached) {
      aSdk->hooking->Detach(aHandle, RED4EXT_OFFSET_TO_ADDR(this->m_address));
      m_attached = false;
    }
  };
};

class ModModuleFactory {
  //std::map<std::string, std::function<ModModule *()>> s_creators;
  std::vector<std::function<void(const RED4ext::Sdk *, RED4ext::PluginHandle)>> s_loads;
  std::vector<std::function<void(const RED4ext::Sdk *, RED4ext::PluginHandle)>> s_unloads;
  std::vector<std::function<void()>> s_registers;
  std::vector<std::function<void()>> s_postRegisters;
  std::vector<IModModuleHook*> s_hooks;

public:
  static ModModuleFactory &GetInstance() {
    static ModModuleFactory s_instance;
    return s_instance;
  }

  // One instance per module for every phase, so what Load sets up is still there in Unload. Created on first use
  // (not during static initialisation) and never deleted, as modules need not be safe to destroy at process exit.
  template <class T> static T *GetModule() {
    static T *s_module = new T();
    return s_module;
  }

  template <class T> void registerClass(const std::string &name) {
    s_loads.emplace_back(
        [](const RED4ext::Sdk *aSdk, RED4ext::PluginHandle aHandle) -> void { GetModule<T>()->Load(aSdk, aHandle); });
    s_unloads.emplace_back(
        [](const RED4ext::Sdk *aSdk, RED4ext::PluginHandle aHandle) -> void { GetModule<T>()->Unload(aSdk, aHandle); });
    s_registers.emplace_back([]() -> void { GetModule<T>()->RegisterTypes(); });
    s_postRegisters.emplace_back([]() -> void { GetModule<T>()->PostRegisterTypes(); });
    //s_registers.insert({name, &T::RegisterTypes});
    //s_postRegisters.insert({name, &T::PostRegisterTypes});
    //s_unloads.insert({name, &T::Unload});
  }

  void registerHook(IModModuleHook *moduleHook) {
    s_hooks.emplace_back(moduleHook);
  }

  //ModModule *create(const std::string &name) {
  //  const auto it = s_creators.find(name);
  //  if (it == s_creators.end())
  //    return nullptr; // not a derived class
  //  return (it->second)();
  //}

  void Load(const RED4ext::Sdk *aSdk, RED4ext::PluginHandle aHandle) {
    for (const auto &load : s_loads) {
      load(aSdk, aHandle);
    }
    for (const auto &hook : s_hooks) {
      hook->Load(aSdk, aHandle);
    }
  }

  void Unload(const RED4ext::Sdk *aSdk, RED4ext::PluginHandle aHandle) {
    for (const auto &unload : s_unloads) {
      unload(aSdk, aHandle);
    }
    for (const auto &hook : s_hooks) {
      hook->Unload(aSdk, aHandle);
    }
  }

  void RegisterTypes() {
    for (const auto &s_register : s_registers) {
      s_register();
    }
  }

  void PostRegisterTypes() {
    for (const auto &postRegister : s_postRegisters) {
      postRegister();
    }
  }
};

// ModModuleFactory::GetInstance()

template <class T> class ModModuleRegister {
public:
  explicit ModModuleRegister(const std::string &name) { ModModuleFactory::GetInstance().registerClass<T>(name); }
};

#define REGISTER_MODULE(derived_class)                                                                            \
  ModModuleRegister<derived_class> s_##derived_class##Creator(#derived_class);

class ModModuleHook : IModModuleHook {
public: 
  explicit ModModuleHook(std::string name, uintptr_t address, void * hook, void ** original) {
    this->m_name = name;
    this->m_address = address;
    this->m_hook = hook;
    this->m_original = original;
    ModModuleFactory::GetInstance().registerHook(this);
  }
};

class ModModuleHookHash : IModModuleHook {
public: 
  explicit ModModuleHookHash(std::string name, uint32_t hash, void * hook, void ** original) {
    this->m_name = name;
    this->m_address = RED4ext::UniversalRelocBase::Resolve(hash) - reinterpret_cast<uintptr_t>(GetModuleHandle(nullptr));
    this->m_hook = hook;
    this->m_original = original;
    ModModuleFactory::GetInstance().registerHook(this);
  }
};


//#define BasicFuncAddr 0x1
//
//inline void BasicFunc(void * a1) {
//
//}

//decltype(&BasicFunc) BasicFunc_Original;
//ModModuleHook<decltype(BasicFunc)> s_BasicFunc(BasicFuncAddr, BasicFunc, BasicFunc_Original);

#define REGISTER_HOOK(retType, func, ...) \
  retType func(__VA_ARGS__); \
  decltype(&func) func##_Original; \
  ModModuleHook s_##func##_Hook(#func, func##_Addr, reinterpret_cast<void*>(&func), reinterpret_cast<void**>(&func##_Original)); \
  retType func(__VA_ARGS__)
  
#define REGISTER_HOOK_HASH(retType, hash, func, ...) \
  retType func(__VA_ARGS__); \
  decltype(&func) func##_Original; \
  ModModuleHookHash s_##func##_Hook(#func, hash, reinterpret_cast<void*>(&func), reinterpret_cast<void**>(&func##_Original)); \
  retType func(__VA_ARGS__)

#define REGISTER_OVERRIDE(original, retType, func, ...)   \
  retType func(__VA_ARGS__); \
  ModModuleHook s_##func##_Hook(#func, \
      func##Addr, \
      reinterpret_cast<void *>(&func),                                 \
      reinterpret_cast<void **>(&original));                                       \
  retType func(__VA_ARGS__)
//REGISTER_HOOK(BasicFunc);