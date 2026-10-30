mod_default_deps_dir()

if(NOT TARGET Detours)
  set(DETOURS_SRC_DIR "${MOD_DEPS_DIR}/detours/src")
  resolve_dependency("${MOD_DEPS_DIR}/detours")

  add_library(Detours STATIC)
  set_target_properties(Detours PROPERTIES FOLDER "Dependencies")

  # own names: configure_red4ext_addresses reads HEADER_FILES and SOURCE_FILES later
  file(GLOB_RECURSE DETOURS_HEADER_FILES ${DETOURS_SRC_DIR}/*.h)
  file(GLOB_RECURSE DETOURS_SOURCE_FILES ${DETOURS_SRC_DIR}/*.cpp)

  # Remove "uimports.cpp" since it throws "detours.h version mismatch" error.
  list(REMOVE_ITEM DETOURS_SOURCE_FILES ${DETOURS_SRC_DIR}/uimports.cpp)

  target_include_directories(Detours PUBLIC ${DETOURS_SRC_DIR})
  target_sources(Detours PRIVATE ${DETOURS_HEADER_FILES} ${DETOURS_SOURCE_FILES})
endif()
