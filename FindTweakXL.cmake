mod_default_deps_dir()

if(NOT TARGET TweakXL)
  add_library(TweakXL INTERFACE)
  # only mods with the tweak_xl submodule use its headers
  if(EXISTS "${MOD_DEPS_DIR}/tweak_xl")
    resolve_dependency("${MOD_DEPS_DIR}/tweak_xl")
    target_include_directories(TweakXL INTERFACE "${MOD_DEPS_DIR}/tweak_xl/support/red4ext")
  endif()
endif()

mod_require(TweakXL 1.12.0)

# setting MOD_TWEAK_XL_DEPENDENCY_ADDED beforehand skips the download
if(NOT DEFINED MOD_TWEAK_XL_DEPENDENCY_ADDED)
  mod_fetch_requirement(TweakXL
    URL https://github.com/psiberx/cp2077-tweak-xl/releases/download/v1.12.0/TweakXL-1.12.0.zip
    SHA256 a7c39b769e6c51d9f27412a101fb87e6a1fb8452f0e37ee0d1d1f3f44e656fa8
  )
  set(MOD_TWEAK_XL_DEPENDENCY_ADDED ON)
endif()
