mod_default_deps_dir()

if(NOT TARGET RED4ext.SDK)
  option(RED4EXT_USE_PCH "" ON)
  option(RED4EXT_HEADER_ONLY "" ON)

  mod_add_dependency(red4ext.sdk)
  set_target_properties(RED4ext.SDK PROPERTIES FOLDER "Dependencies")

  mark_as_advanced(
    RED4EXT_BUILD_EXAMPLES
    RED4EXT_USE_PCH
    RED4EXT_INSTALL
  )
endif()

if(NOT DEFINED MOD_RED4EXT_SDK_DIR)
  set(MOD_RED4EXT_SDK_DIR "${MOD_DEPS_DIR}/red4ext.sdk")
endif()
