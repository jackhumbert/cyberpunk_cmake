mod_default_deps_dir()

if(NOT TARGET TweakXL)
  add_library(TweakXL INTERFACE)
  # only mods with the tweak_xl submodule use its headers
  if(EXISTS "${MOD_DEPS_DIR}/tweak_xl")
    resolve_dependency("${MOD_DEPS_DIR}/tweak_xl")
    target_include_directories(TweakXL INTERFACE "${MOD_DEPS_DIR}/tweak_xl/support/red4ext")
  endif()
endif()

mod_require(TweakXL 1.13.0)

# setting MOD_TWEAK_XL_DEPENDENCY_ADDED beforehand skips the download
if(NOT DEFINED MOD_TWEAK_XL_DEPENDENCY_ADDED)
  mod_fetch_requirement(TweakXL
    URL https://github.com/psiberx/cp2077-tweak-xl/releases/download/v1.13.0/TweakXL-1.13.0.zip
    SHA256 38f5706fad192d8dcc368b7a78f1f0abb8e5f848ed31cea9313d118ff92947be
  )
  set(MOD_TWEAK_XL_DEPENDENCY_ADDED ON)
endif()
