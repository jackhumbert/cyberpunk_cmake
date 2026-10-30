#[[Configures the installation of the mod from `MOD_GAME_DIR` to `CYBERPUNK_2077_GAME_DIR`
Uses these variables:
* MOD_GAME_DIR
* MOD_GAME_DIR_DEBUG
* CYBERPUNK_2077_GAME_DIR
]]
option(MOD_INSTALL_PREREQS "Install the requirements as well as the game_dir" OFF)
macro(configure_install)
  if(${PROJECT_IS_TOP_LEVEL} OR ${MOD_INSTALL_PREREQS})
    # The trailing slash installs the folders' contents as they are at install time. game_dir is filled by the
    # build, so listing it here at configure time missed everything on a first configure and any new folder after.
    install(DIRECTORY ${MOD_GAME_DIR}/
      DESTINATION ${CYBERPUNK_2077_GAME_DIR}
      OPTIONAL)
    install(DIRECTORY ${MOD_GAME_DIR_DEBUG}/
      DESTINATION ${CYBERPUNK_2077_GAME_DIR}
      OPTIONAL)
  endif()
endmacro()
