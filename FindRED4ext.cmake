mod_require(RED4ext 1.31.0)

# setting MOD_RED4EXT_DEPENDENCY_ADDED beforehand skips the download
if(NOT DEFINED MOD_RED4EXT_DEPENDENCY_ADDED)
  mod_fetch_requirement(RED4ext
    URL https://github.com/wopss/RED4ext/releases/download/v1.31.0/red4ext-1.31.0.zip
    SHA256 b9ae4351f547f90af58dfbf7445d45c55cd5ba24fbee27fb16fb5d91e9df621e
  )
  set(MOD_RED4EXT_DEPENDENCY_ADDED ON)
endif()
