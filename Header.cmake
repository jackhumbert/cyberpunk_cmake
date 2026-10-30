# Header generation

# Per mod, in its build folder: a mod nested in another (a dependency added with add_subdirectory) gets its own
set(MOD_HEADER_TXT_FILE ${MOD_BINARY_DIR}/Header.txt)

configure_file(${CYBERPUNK_CMAKE_FILES}/Header.txt.in ${MOD_HEADER_TXT_FILE})
