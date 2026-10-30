if(NOT TARGET pugixml-static)
  set(CMAKE_INSTALL_PREFIX ${PROJECT_BINARY_DIR}/install)
  mod_add_dependency(pugixml EXCLUDE_FROM_ALL)
  target_compile_definitions(pugixml-static PUBLIC
    _ITERATOR_DEBUG_LEVEL=0
  )
endif()
