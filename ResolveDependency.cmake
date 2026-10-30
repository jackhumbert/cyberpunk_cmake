#[[Checks out a dependency submodule when its folder is empty. Relative paths are from the current source dir:
resolve_dependency(deps/red_lib)
resolve_dependency(${MOD_DEPS_DIR}/red_lib)
]]
function(resolve_dependency DEP_PATH)
  cmake_path(ABSOLUTE_PATH DEP_PATH BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}" NORMALIZE OUTPUT_VARIABLE DEP_DIR)
  file(GLOB DEP_CONTENTS "${DEP_DIR}/*")
  if(DEP_CONTENTS)
    return()
  endif()

  find_package(Git QUIET)
  if(NOT GIT_FOUND)
    message(FATAL_ERROR "${DEP_DIR} is empty and git was not found to check it out")
  endif()

  # the superproject is whichever checkout holds the folder, which is not always this project (MOD_DEPS_DIR)
  get_filename_component(DEP_PARENT "${DEP_DIR}" DIRECTORY)
  if(EXISTS "${DEP_PARENT}")
    execute_process(COMMAND ${GIT_EXECUTABLE} rev-parse --show-toplevel
      WORKING_DIRECTORY "${DEP_PARENT}"
      OUTPUT_VARIABLE SUPERPROJECT_DIR
      OUTPUT_STRIP_TRAILING_WHITESPACE
      RESULT_VARIABLE GIT_RESULT
      ERROR_QUIET
    )
  endif()
  if(NOT EXISTS "${DEP_PARENT}" OR NOT GIT_RESULT EQUAL 0)
    message(WARNING "${DEP_DIR} is empty and not inside a git checkout, so it cannot be checked out")
    return()
  endif()

  file(RELATIVE_PATH DEP_RELATIVE "${SUPERPROJECT_DIR}" "${DEP_DIR}")
  message(STATUS "Checking out ${DEP_RELATIVE} in ${SUPERPROJECT_DIR}")
  execute_process(COMMAND ${GIT_EXECUTABLE} submodule update --init -- ${DEP_RELATIVE}
    WORKING_DIRECTORY "${SUPERPROJECT_DIR}"
    RESULT_VARIABLE GIT_RESULT
  )
  if(NOT GIT_RESULT EQUAL 0)
    message(WARNING "git submodule update --init ${DEP_RELATIVE} failed in ${SUPERPROJECT_DIR}")
  endif()
endfunction()

#[[Adds a dependency's CMake project from `MOD_DEPS_DIR/<name>`, checking out its submodule first if needed:
mod_add_dependency(red_lib)
mod_add_dependency(pugixml EXCLUDE_FROM_ALL)
Its build folder is `deps/<name>` in the current build folder, as `add_subdirectory(deps/<name>)` gives, so a mod
nested in another builds its own copy where it did before, and a `MOD_DEPS_DIR` outside the source tree works too.
]]
function(mod_add_dependency NAME)
  mod_default_deps_dir()
  resolve_dependency("${MOD_DEPS_DIR}/${NAME}")
  add_subdirectory("${MOD_DEPS_DIR}/${NAME}" "${CMAKE_CURRENT_BINARY_DIR}/deps/${NAME}" ${ARGN})
endfunction()

# For Find modules used before `configure_mod`, which sets MOD_DEPS_DIR
macro(mod_default_deps_dir)
  if(NOT DEFINED MOD_DEPS_DIR)
    set(MOD_DEPS_DIR "${PROJECT_SOURCE_DIR}/deps")
  endif()
endmacro()
