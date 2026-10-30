# Cyberpunk CMake Mod Tools

This is a set of CMake scripts & tools to make creating, developing, depending on other mods, and releasing Cyberpunk 2077 mods easier.

## Features of this toolset:

* Configure mod and all components/options from `CMakeLists.txt` file
* C++ RED4ext plugin support
    * Integrated hook address-finding with Zoltan
    * Autopopulating VersionInfo template file
* Input loader support
* Redscript support
    * Dependency support - compiles submodule redscripts into a local final.redscripts file to lint against
    * Compiles all redscript files into a single "packed" file for easier updating
* TweakXL support
    * Compiles all .yaml files into a single "packed" file
* Archive & ArchiveXL support
* Automatic uninstall.bat script generation at relevant locations (r6/scripts & red4ext/plugins)
* Easily generate releases with custom formats

## Example CMakeLists.txt

```cmake
cmake_minimum_required(VERSION 3.24)

list(APPEND CMAKE_MODULE_PATH "${CMAKE_SOURCE_DIR}/cmake")
list(APPEND CMAKE_MODULE_PATH "${CMAKE_SOURCE_DIR}/deps/cyberpunk_cmake")
list(APPEND CMAKE_MODULE_PATH "${CMAKE_SOURCE_DIR}/deps/red4ext.sdk/cmake")

# version from the latest vX.Y.Z tag
include(ConfigureVersionFromGit)
configure_version_from_git()

project(project_slug VERSION ${GIT_VERSION_MAJOR}.${GIT_VERSION_MINOR}.${GIT_VERSION_PATCH} LANGUAGES NONE)

include(CyberpunkMod)

configure_mod(
  NAME "Project Name"
  AUTHOR "Your Name"
  URL "https://github.com/your_name/your_repo"
  LICENSE "Licensed under the MIT license. See the license.md in the root project for details."
)

find_program(ZOLTAN_CLANG_EXE NAMES zoltan-clang.exe PATHS "${MOD_TOOLS_DIR}" CACHE)
find_program(CYBERPUNK_2077_EXE NAMES Cyberpunk2077.exe PATHS "${CYBERPUNK_2077_GAME_DIR}/bin/x64" DOC "Cyberpunk2077.exe Executable File" CACHE)
find_program(REDSCRIPT_CLI_EXE NAMES redscript-cli.exe PATHS "${MOD_TOOLS_DIR}" CACHE)

# RED4ext plugin & addresses found by Zoltan
configure_red4ext(red4ext)
configure_red4ext_addresses(Main.cpp Addresses.hpp)

# Redscript 
configure_redscript(redscript)

# Archive/.xl management
configure_archives(mod.archive mod.archive.xl)

# Tweaks
configure_tweaks(tweaks)

# Inputs
configure_inputs(inputs/${MOD_SLUG}.xml)

# Release zip file location/name
configure_release(${MOD_SLUG}_${MOD_VERSION_STR}.zip)

# Copy readme & license to any mod folders created
configure_folder_file(readme.md)
configure_folder_file(license.md)

# Install game_dir to Cyberpunk game directory
configure_install()

# Uninstall script generation
configure_uninstall()
```

## Dependencies

`find_package` modules for the usual submodules, each added once however many mods ask for it:
`RED4ext.SDK`, `RedLib`, `Detours`, `Spdlog`, `Pugixml`, `ArchiveXL`, `TweakXL`, `RedscriptCAPI`, and the mods
`ModSettings` and `InputLoader`. A module of the same name in a mod's own `cmake/` folder is found first.

They look in `deps/` in the project, or in another folder given with `configure_mod(... DEPS_DIR <path>)`, and run
`git submodule update --init` for a dependency whose folder is empty.

## Requirements

`MOD_REQUIREMENTS` is written to `requirements.md` by `configure_release` and added to the release notes.
The Find modules add their own minimum versions; a mod adds or raises one with `mod_require`:

```cmake
find_package(ArchiveXL)                                         # ArchiveXL 1.28.0+
mod_require(ArchiveXL 1.28.3 NOTE "optional on game 2.5+")      # ArchiveXL 1.28.3+ (optional on game 2.5+)
mod_require("Mod Settings" 0.2.23 OPTIONAL)                     # Mod Settings 0.2.23+ (optional)
```

The higher version wins whichever call comes first, so a Find module never lowers a mod's floor.

With `-DMOD_DOWNLOAD_REQUIREMENTS=ON`, the RED4ext, ArchiveXL and TweakXL modules also download a pinned,
SHA256-checked release of each into `game_dir_requirements` (`MOD_INSTALL_PREREQS` installs it with the mod).
`MOD_<NAME>_DOWNLOAD_URL` and `MOD_<NAME>_DOWNLOAD_SHA256` pick another release, e.g. `MOD_RED4EXT_DOWNLOAD_URL`.

## Templates:

* [Full demo with all components](https://github.com/jackhumbert/cyberpunk_cmake_mod)