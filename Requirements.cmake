option(MOD_DOWNLOAD_REQUIREMENTS "Download the pinned RED4ext, ArchiveXL and TweakXL releases into game_dir_requirements" OFF)

#[[Adds a line to the release's requirements list (`MOD_REQUIREMENTS`, written to requirements.md by `configure_release`):
mod_require(ArchiveXL 1.28.3)
mod_require("Mod Settings" 0.2.23 OPTIONAL)
mod_require(ArchiveXL 1.28.3 NOTE "optional on game 2.5+")
Calling it again for a name keeps the higher of the two versions, and keeps the earlier note unless a new one is given,
so a mod can raise a floor that a Find module sets, before or after `find_package`. Lines added to `MOD_REQUIREMENTS`
by hand in the same "<name> <version>+" form (with or without a leading v) are matched too.
]]
function(mod_require NAME VERSION)
  cmake_parse_arguments(PARSE_ARGV 2 ARG "OPTIONAL" "NOTE" "")
  if(ARG_OPTIONAL AND NOT DEFINED ARG_NOTE)
    set(ARG_NOTE "optional")
  endif()

  string(REGEX REPLACE "([][+.*?()^$|\\\\])" "\\\\\\1" NAME_REGEX "${NAME}")
  set(VERSION_PREFIX "")
  set(FOUND OFF)
  set(REQUIREMENTS)
  foreach(ENTRY IN LISTS MOD_REQUIREMENTS)
    if(NOT FOUND AND ENTRY MATCHES "^${NAME_REGEX} (v?)([0-9][0-9.]*)\\+( \\((.*)\\))?$")
      set(FOUND ON)
      set(VERSION_PREFIX "${CMAKE_MATCH_1}")
      if(CMAKE_MATCH_2 VERSION_GREATER VERSION)
        set(VERSION "${CMAKE_MATCH_2}")
      endif()
      if(NOT DEFINED ARG_NOTE)
        set(ARG_NOTE "${CMAKE_MATCH_4}")
      endif()
      list(APPEND REQUIREMENTS "@MOD_REQUIRE_LINE@")
    else()
      list(APPEND REQUIREMENTS "${ENTRY}")
    endif()
  endforeach()

  set(LINE "${NAME} ${VERSION_PREFIX}${VERSION}+")
  if(NOT "${ARG_NOTE}" STREQUAL "")
    string(APPEND LINE " (${ARG_NOTE})")
  endif()

  if(FOUND)
    list(TRANSFORM REQUIREMENTS REPLACE "^@MOD_REQUIRE_LINE@$" "${LINE}")
  else()
    list(APPEND REQUIREMENTS "${LINE}")
  endif()
  set(MOD_REQUIREMENTS "${REQUIREMENTS}" PARENT_SCOPE)
endfunction()

#[[Downloads a pinned release zip and extracts it into game_dir_requirements, when `MOD_DOWNLOAD_REQUIREMENTS` is on:
mod_fetch_requirement(RED4ext URL <zip url> SHA256 <hash>)
`MOD_<NAME>_DOWNLOAD_URL` (and `MOD_<NAME>_DOWNLOAD_SHA256`, checked when set) fetch another release instead, with
<NAME> upper-cased: MOD_RED4EXT_DOWNLOAD_URL, MOD_ARCHIVEXL_DOWNLOAD_URL, MOD_TWEAKXL_DOWNLOAD_URL.
Each zip is downloaded once into the build's downloads folder; `MOD_FORCE_UPDATE_DEPS` downloads and extracts it again.
]]
function(mod_fetch_requirement NAME)
  cmake_parse_arguments(PARSE_ARGV 1 ARG "" "URL;SHA256" "")
  if(NOT MOD_DOWNLOAD_REQUIREMENTS)
    return()
  endif()

  string(MAKE_C_IDENTIFIER "${NAME}" ID)
  string(TOUPPER "${ID}" ID)
  get_property(FETCHED GLOBAL PROPERTY MOD_REQUIREMENT_FETCHED_${ID})
  if(FETCHED)
    return()
  endif()
  set_property(GLOBAL PROPERTY MOD_REQUIREMENT_FETCHED_${ID} ON)

  if(DEFINED MOD_${ID}_DOWNLOAD_URL)
    set(ARG_URL "${MOD_${ID}_DOWNLOAD_URL}")
    set(ARG_SHA256 "${MOD_${ID}_DOWNLOAD_SHA256}")
  endif()

  get_filename_component(ZIP_NAME "${ARG_URL}" NAME)
  set(ZIP "${CMAKE_BINARY_DIR}/downloads/${ZIP_NAME}")
  set(EXTRACTED_MARKER "${ZIP}.extracted")

  if(NOT EXISTS "${ZIP}" OR MOD_FORCE_UPDATE_DEPS)
    message(STATUS "Downloading ${NAME}: ${ARG_URL}")
    file(DOWNLOAD "${ARG_URL}" "${ZIP}.part" STATUS DOWNLOAD_STATUS)
    list(GET DOWNLOAD_STATUS 0 DOWNLOAD_ERROR)
    if(DOWNLOAD_ERROR EQUAL 0 AND ARG_SHA256)
      file(SHA256 "${ZIP}.part" DOWNLOAD_SHA256)
      if(NOT DOWNLOAD_SHA256 STREQUAL ARG_SHA256)
        set(DOWNLOAD_ERROR 1)
        set(DOWNLOAD_STATUS "1;SHA256 ${DOWNLOAD_SHA256}, expected ${ARG_SHA256}")
      endif()
    endif()
    if(NOT DOWNLOAD_ERROR EQUAL 0)
      file(REMOVE "${ZIP}.part")
      list(GET DOWNLOAD_STATUS 1 DOWNLOAD_MESSAGE)
      message(WARNING "Could not download ${NAME} (${DOWNLOAD_MESSAGE}); game_dir_requirements will not have it")
      return()
    endif()
    file(RENAME "${ZIP}.part" "${ZIP}")
    file(REMOVE "${EXTRACTED_MARKER}")
  endif()

  if(NOT EXISTS "${EXTRACTED_MARKER}")
    file(ARCHIVE_EXTRACT INPUT "${ZIP}" DESTINATION "${TOP_MOD_SOURCE_DIR}/game_dir_requirements/")
    file(TOUCH "${EXTRACTED_MARKER}")
  endif()
endfunction()
