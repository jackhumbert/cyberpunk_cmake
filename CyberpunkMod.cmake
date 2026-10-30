set(CYBERPUNK_CMAKE_MODULE_PATH ${CMAKE_CURRENT_LIST_DIR})
set(CYBERPUNK_CMAKE_SCRIPTS ${CYBERPUNK_CMAKE_MODULE_PATH}/scripts)
set(CYBERPUNK_CMAKE_FILES ${CYBERPUNK_CMAKE_MODULE_PATH}/files)
set(CYBERPUNK_CMAKE_TOOLS ${CYBERPUNK_CMAKE_MODULE_PATH}/tools)
set(CYBERPUNK_CMAKE_INCLUDE ${CYBERPUNK_CMAKE_MODULE_PATH}/include)

set(CMAKE_INSTALL_PREFIX ${PROJECT_BINARY_DIR}/install)

set(CYBERPUNK_2077_GAME_DIR "C:/Program Files (x86)/Steam/steamapps/common/Cyberpunk 2077" CACHE STRING "Cyberpunk 2077 game directory")
set(CYBERPUNK_2077_REDSCRIPT_BACKUP "${CYBERPUNK_2077_GAME_DIR}/r6/cache/final.redscripts")

set_property(GLOBAL PROPERTY USE_FOLDERS ON)

string(TIMESTAMP CURRENT_YEAR "%Y")

include(${CMAKE_CURRENT_LIST_DIR}/Requirements.cmake)
include(${CMAKE_CURRENT_LIST_DIR}/ResolveDependency.cmake)

#[[Configures the main `MOD_SLUG` target - can be passed a number of argument name/value pairs, which sets the MOD_<name> variable:
* NAME
* SLUG
* PREFIX
* DESCRIPTION
* URL
* AUTHOR
* VERSION
* LICENSE
* COPYRIGHT
* DEPS_DIR - folder holding the dependency submodules the Find modules use (default `deps` in the project)
]]
macro(configure_mod)
  unset(MOD_PREFIX)
  set(CONFIGURE_MOD_OPTIONS NONE)
  set(CONFIGURE_MOD_ONE_VALUE NAME SLUG DESCRIPTION URL AUTHOR VERSION LICENSE PREFIX COPYRIGHT DEPS_DIR)
  set(CONFIGURE_MOD_MULTI_VALUE NONE2)
  cmake_parse_arguments(MOD "${CONFIGURE_MOD_OPTIONS}" "${CONFIGURE_MOD_ONE_VALUE}" "${CONFIGURE_MOD_MULTI_VALUE}" ${ARGN})

  if(NOT DEFINED MOD_SLUG)
    set(MOD_SLUG "${PROJECT_NAME}")
  endif()

  if(NOT DEFINED MOD_PREFIX)
    set(MOD_PREFIX ${MOD_SLUG})
  endif()
  
  # Seed CI workflows for a new mod, but never overwrite ones the repo already has
  # (they carry per-mod steps such as the Nexus Mods upload).
  if(${PROJECT_IS_TOP_LEVEL})
    foreach(_WORKFLOW build.yaml release.yaml)
      if(NOT EXISTS ${CMAKE_CURRENT_SOURCE_DIR}/.github/workflows/${_WORKFLOW})
        configure_file(${CYBERPUNK_CMAKE_FILES}/${_WORKFLOW} ${CMAKE_CURRENT_SOURCE_DIR}/.github/workflows/${_WORKFLOW} COPYONLY)
      endif()
    endforeach()
  endif()

  if(DEFINED GITHUB_ENV AND ${PROJECT_IS_TOP_LEVEL})
    if(EXISTS "${GITHUB_ENV}")
      file(APPEND "${GITHUB_ENV}" "MOD_SLUG=${MOD_SLUG}\n")
    else()
      message(WARNING "GITHUB_ENV file does not exist: ${GITHUB_ENV}")
    endif()
  endif()

  if(NOT DEFINED MOD_COPYRIGHT)
    set(MOD_COPYRIGHT "Copyright (c) ${CURRENT_YEAR} ${MOD_AUTHOR}. All rights reserved.")
  endif()

  if(NOT DEFINED MOD_DEPS_DIR)
    set(MOD_DEPS_DIR "${PROJECT_SOURCE_DIR}/deps")
  endif()

  if(DEFINED MOD_SOURCE_DIR)
    set(PARENT_MOD_SOURCE_DIR ${MOD_SOURCE_DIR})
    set(TOP_MOD_SOURCE_DIR ${MOD_SOURCE_DIR})
  else()
    set(TOP_MOD_SOURCE_DIR ${PROJECT_SOURCE_DIR})
  endif()
  # for a nested mod, the folder add_subdirectory gave it (within the build even when DEPS_DIR is not in the source)
  set(MOD_BINARY_DIR ${PROJECT_BINARY_DIR})

  set(MOD_SOURCE_DIR "${PROJECT_SOURCE_DIR}")
  set(MOD_TOOLS_DIR ${CYBERPUNK_CMAKE_TOOLS})

  set(MOD_REQUIREMENTS)

  if(DEFINED PARENT_MOD_SOURCE_DIR)
    set(MOD_GAME_DIR "${PARENT_MOD_SOURCE_DIR}/game_dir_requirements")
    set(MOD_GAME_DIR_DEBUG "${PARENT_MOD_SOURCE_DIR}/game_dir_requirements_debug")
  else()
    set(MOD_GAME_DIR "${MOD_SOURCE_DIR}/game_dir")
    set(MOD_GAME_DIR_DEBUG "${MOD_SOURCE_DIR}/game_dir_debug")
  endif()
  
  set(${MOD_PREFIX}_GAME_DIR_FILES)
  set(${MOD_PREFIX}_GAME_DIR_FOLDERS)
  set(${MOD_PREFIX}_UNINSTALL_LOCATIONS)
  
  unset(LOAD_TWEAKS_FROM_RED4EXT)
  unset(LOAD_ARCHIVES_FROM_RED4EXT)
  unset(LOAD_INPUTS_FROM_RED4EXT)
  unset(LOAD_REDSCRIPT_FROM_RED4EXT)

  # load all the components
  file(GLOB CONFIGURE_COMPONENTS RELATIVE "${CYBERPUNK_CMAKE_MODULE_PATH}" "${CYBERPUNK_CMAKE_MODULE_PATH}/components/*.cmake" )
  foreach(COMPONENT ${CONFIGURE_COMPONENTS})
    get_filename_component(COMPONENT_NAME ${COMPONENT} NAME_WLE)
    # message(STATUS "Found component: ${COMPONENT_NAME}")
    include(components/${COMPONENT_NAME})
  endforeach()

  set(MOD_VERSION_MAJOR ${PROJECT_VERSION_MAJOR})
  set(MOD_VERSION_MINOR ${PROJECT_VERSION_MINOR})
  set(MOD_VERSION_PATCH ${PROJECT_VERSION_PATCH})
  # set(MOD_VERSION_STR "v${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}.${PROJECT_VERSION_PATCH}")
  set(MOD_VERSION_STR ${GIT_VERSION_STR_FULL})

  message(STATUS "Configuring ${MOD_NAME} ${MOD_VERSION_STR}")

  if(PROJECT_IS_TOP_LEVEL)
    set(FOLDER_PREFIX)
    # set(MOD_TARGET_PREFIX)
  else()
    set(FOLDER_PREFIX "${MOD_NAME}/")
    # set(MOD_TARGET_PREFIX "${MOD_SLUG}_")
  endif()

  add_custom_target(${MOD_SLUG} ALL)

  set_target_properties(${MOD_SLUG} PROPERTIES FOLDER "${FOLDER_PREFIX}")
endmacro()

macro(print_rel_dir MESSAGE LOCATION)
  file(RELATIVE_PATH RELATIVE_LOCATION "${TOP_MOD_SOURCE_DIR}" "${LOCATION}")
  message(STATUS "${MESSAGE} '${RELATIVE_LOCATION}'")
endmacro()

function(process_arg LIST_IN LIST_OUT_STR RELATIVE_PATH)
  if("${ARGV3}" STREQUAL "")
    set(GLOB "*")
  else()
    set(GLOB "${ARGV3}")
  endif()
  set(LIST_OUT)
  foreach(LIST_FILE ${LIST_IN})
    cmake_path(IS_RELATIVE LIST_FILE LIST_FILE_IS_RELATIVE)
    if(LIST_FILE_IS_RELATIVE)
      set(WORKING_PATH ${RELATIVE_PATH}/${LIST_FILE})
    else()
      set(WORKING_PATH ${LIST_FILE})
    endif()
    if(IS_DIRECTORY ${WORKING_PATH})
      file(GLOB_RECURSE WORKING_FILES LIST_DIRECTORIES false ${WORKING_PATH}/${GLOB})
      foreach(WORKING_FILE ${WORKING_FILES})
        list(APPEND LIST_OUT ${WORKING_FILE})
      endforeach()
    else()
      list(APPEND LIST_OUT ${WORKING_PATH})
    endif()
  endforeach()
  set(${LIST_OUT_STR} ${LIST_OUT} PARENT_SCOPE)
endfunction()
