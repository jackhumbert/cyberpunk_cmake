mod_default_deps_dir()

if(NOT TARGET ArchiveXL)
  add_library(ArchiveXL INTERFACE)
  # only mods with the archive_xl submodule use its headers
  if(EXISTS "${MOD_DEPS_DIR}/archive_xl")
    resolve_dependency("${MOD_DEPS_DIR}/archive_xl")
    target_include_directories(ArchiveXL INTERFACE "${MOD_DEPS_DIR}/archive_xl/support/red4ext")
  endif()
endif()

mod_require(ArchiveXL 1.29.0)

# setting MOD_ARCHIVE_XL_DEPENDENCY_ADDED beforehand skips the download
if(NOT DEFINED MOD_ARCHIVE_XL_DEPENDENCY_ADDED)
  mod_fetch_requirement(ArchiveXL
    URL https://github.com/psiberx/cp2077-archive-xl/releases/download/v1.29.0/ArchiveXL-1.29.0.zip
    SHA256 bce0689b153281a235dcc270279d9d61ff67aa01e1d026f79001fe70b9156b72
  )
  set(MOD_ARCHIVE_XL_DEPENDENCY_ADDED ON)
endif()
