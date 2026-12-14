mod_require(RED4ext 1.32.0)

# setting MOD_RED4EXT_DEPENDENCY_ADDED beforehand skips the download
if(NOT DEFINED MOD_RED4EXT_DEPENDENCY_ADDED)
  mod_fetch_requirement(RED4ext
    URL https://github.com/wopss/RED4ext/releases/download/v1.32.0/red4ext-1.32.0.zip
    SHA256 c2b3ea72c6a3350b1b6de1bfea601badbdf39ade8f430c1ac6dc0f09dea341ee
  )
  set(MOD_RED4EXT_DEPENDENCY_ADDED ON)
endif()
