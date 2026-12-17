if(${CMAKE_VERSION} VERSION_LESS 3.20)
  set(message "CMake >= 3.20 is required for mc-rtc-superbuild")
  if(UNIX)
    if(APPLE)
      set(SCRIPT_SUFFIX macos)
    else()
      set(SCRIPT_SUFFIX linux)
    endif()
    set(message
        "${message}\nYou can run:\n${CMAKE_SOURCE_DIR}/utils/bootstrap-${SCRIPT_SUFFIX}.sh\nto prepare your system for mc-rtc-superbuild"
    )
  else()
    set(message
        "${message}\nYou can download a recent version of CMake from https://cmake.org/download/"
    )
  endif()
  message(FATAL_ERROR ${message})
endif()
cmake_minimum_required(VERSION 3.20)

if(${CMAKE_SOURCE_DIR} STREQUAL ${CMAKE_BINARY_DIR})
  message(FATAL_ERROR "Do not run cmake inside mc-rtc-superbuild folder, it will break.
  Please remove CMakeCache.txt and the CMakeFiles folder that were just created"
  )
endif()

project(mc_rtc_superbuild LANGUAGES C CXX)
include(CTest)
enable_testing()

if(${CMAKE_GENERATOR} STREQUAL "Ninja")
  message(STATUS "Using Generator: Ninja")
  message(
    STATUS
      "To prevent excessive ressource usage, forcing Ninja to build ${PROJECT_NAME} on a single core. Subprojects will be built in parallel according to their own requirements."
  )
  set_property(GLOBAL APPEND PROPERTY JOB_POOLS no_parallel=1)
  # Initialize JOB_POOL_COMPILE on all targets The trick here is that mc-rtc-superbuild
  # configures and builds sub-projects by re-running cmake, thus they do not inherit
  # from this property and can themselves be built in parallel
  set(CMAKE_JOB_POOL_COMPILE no_parallel)
endif()

find_program(CCACHE_PROGRAM ccache)
# For ccache < 4.8
if(CCACHE_PROGRAM)
  message(NOTICE "Selected CCache: ${CCACHE_PROGRAM}")
  get_filename_component(CCACHE_BASE_DIR "${SOURCE_DESTINATION}" REALPATH)
  set(ccacheEnv
      # Rewrite all absolute paths that contain the CCACHE_BASEDIR into relative paths
      # This is done to ensure that the cache will be used even if the project is pulled
      # in a different tree location
      # than the one used for generating the cache (e.g docker workspace path, other
      # user's machine, etc)
      # See https://ccache.dev/manual/4.10.2.html#_compiling_in_different_directories
      CCACHE_BASEDIR=${CCACHE_BASE_DIR}
      # umask: Ignore differences in file creation permissions across builds
      # locale: Ignore differences in compiler message localizations
      # pch_defines: Relax strict macro validation when using precompiled headers
      # file_macro: Ensure __FILE__ macros expand to relative paths (works with CCACHE_BASEDIR)
      # include_file_ctime: Ignore changes to header file change times (ctime), which shift during Git checkouts
      # include_file_mtime: Ignore changes to header file modification times (mtime)
      # time_macros: Ignore __DATE__ and __TIME__ expansions to prevent invalidations based on build timestamp
      CCACHE_SLOPPINESS=umask,locale,pch_defines,file_macro,include_file_ctime,include_file_mtime,time_macros
      CCACHE_NOHASHDIR=true
  )
  set(CMAKE_C_COMPILER_LAUNCHER ${CMAKE_COMMAND} -E env ${ccacheEnv} ${CCACHE_PROGRAM})
  set(CMAKE_CXX_COMPILER_LAUNCHER ${CMAKE_COMMAND} -E env ${ccacheEnv}
                                  ${CCACHE_PROGRAM}
  )
  if(${CYTHON_USE_CCACHE})
    # Define a compiler launcher for cython This is not supported by default, in our
    # tools we will need to explicitely use it in cython's setup.py
    set(CYTHON_C_COMPILER_LAUNCHER ${CCACHE_PROGRAM})
  endif()
endif()
# For ccache >= 4.8 (from ubuntu noble) cmake-format off if(CCACHE_PROGRAM)
# message(NOTICE "Selected CCache: ${CCACHE_PROGRAM}") # path is
# /home/vscode/workspace/devel, rewrite as /home/vscode
# get_filename_component(CCACHE_BASE_DIR "${SOURCE_DESTINATION}/../.." REALPATH)
# message(STATUS "ccache base_dir is: ${CCACHE_BASE_DIR}") set(CMAKE_C_COMPILER_LAUNCHER
# ${CCACHE_PROGRAM} base_dir=${CCACHE_BASE_DIR} hash_dir=false
# sloppiness="umask,locale,no_hash_dir,pch_defines,file_macro,include_file_ctime" )
# set(CMAKE_CXX_COMPILER_LAUNCHER ${CCACHE_PROGRAM} base_dir=${CCACHE_BASE_DIR}
# hash_dir=false
# sloppiness="umask,locale,no_hash_dir,pch_defines,file_macro,include_file_ctime" )
# endif() cmake-format on

if(NOT CMAKE_BUILD_TYPE
   AND NOT CMAKE_CONFIGURATION_TYPES
   AND NOT ENV{CMAKE_BUILD_TYPE}
)
  message(STATUS "Setting default build type to RelWithDebInfo as none was provided")
  set(CMAKE_BUILD_TYPE
      "RelWithDebInfo"
      CACHE STRING "Choose the type of a build" FORCE
  )
endif()

if(EMSCRIPTEN)
  if(NOT DEFINED ENV{EMSDK})
    message(FATAL_ERROR "EMSDK not present in environment")
  endif()

  set(CMAKE_INSTALL_PREFIX
      "$ENV{EMSDK}/upstream/emscripten/system"
      CACHE PATH "" FORCE
  )
endif()

include(cmake/detect-system.cmake)
include(cmake/project.cmake)

if(APPLE)
  include(cmake/macos-dependencies.cmake)
endif()

if(WIN32)
  include(cmake/win32-dependencies.cmake)
endif()

if(EMSCRIPTEN)
  include(cmake/emscripten-dependencies.cmake)
endif()

if(UNIX)
  # Workaround for Boost, cmake does not include this path by default
  set(ENV{CMAKE_PREFIX_PATH} "/usr/lib/x86_64-linux-gnu:$ENV{CMAKE_PREFIX_PATH}")
  set(ENV{PKG_CONFIG_PATH}
      "${CMAKE_INSTALL_PREFIX}/share/pkgconfig:$ENV{PKG_CONFIG_PATH}"
  )
endif()

if(UNIX
   AND NOT APPLE
   AND NOT EMSCRIPTEN
)
  include(cmake/linux-dependencies.cmake)
endif()

include(mc_rtc.cmake)
include(uri.cmake)

add_subdirectory(robots)

set_property(GLOBAL PROPERTY ADDED_EXTENSIONS)

add_subdirectory(extensions)

# Personal projects can go here although that is not recommended PERSONAL_PROJECTS

# No more personal projects past this point

message(
  "
================================================================================
**
** mc-rtc-superbuild is now ready, the following special targets are available:
** - clone: clone all projects into their location, or update remote/branch
** - update: update all projects at once
** - uninstall: uninstall all projects at once
**
** You can also use the [COMMAND]-[NAME] form to update particular projects
**
** Or use your regular build command to build all projects
**
** - - - - - - - - - - - - - - - - - - - - - - - - - - - -"
)

# This option may be used by CI to override the shell
# This is meant to be used when the shell used for building differs
# from the one used at runtime
option(SUPERBUILD_OVERRIDE_SHELL "Manually override shell (zsh or bash)" "")
if(SUPERBUILD_OVERRIDE_SHELL STREQUAL "zsh")
  set(RC_FILE ".zshrc")
elseif(SUPERBUILD_OVERRIDE_SHELL STREQUAL "bash")
  set(RC_FILE ".bashrc")
else()
  # Defaults to bash
  set(CURRENT_SHELL "bash")
  set(RC_FILE ".bashrc")

  if("$ENV{SHELL}" STREQUAL "/usr/bin/zsh" OR "$ENV{SHELL}" STREQUAL "/bin/zsh")
    set(CURRENT_SHELL "zsh")
    set(RC_FILE ".zshrc")
  elseif("$ENV{SHELL}" STREQUAL "/usr/bin/bash" OR "$ENV{SHELL}" STREQUAL "/bin/bash")
    # default
  else()
    message(WARNING "Current shell could not be detected, assuming bash")
  endif()

  message(STATUS "Detected shell: ${CURRENT_SHELL}")
endif()

set(FINAL_MESSAGE
    "**
** Source will be cloned in ${SOURCE_DESTINATION}
**
** Build will be generated in:
** - mc-rtc-superbuild: ${CMAKE_BINARY_DIR}
**   Build targets here can be used to update/build/install all projects in the superbuild (and its extensions).
**   This is the recommended way to build as it ensures that all changes will be taken into account and avoid potential ABI inconsistencies.
** - Each project's build files will be in ${BUILD_DESTINATION}/<project_name>
**
** Please add the following lines to your ${RC_FILE} file:
**
** source ${CMAKE_INSTALL_PREFIX}/setup_mc_rtc.sh
**
================================================================================
"
)

set(FINAL_COMMAND "export PATH=${CMAKE_INSTALL_PREFIX}/bin:$PATH
export PKG_CONFIG_PATH=${CMAKE_INSTALL_PREFIX}/lib/pkgconfig:$PKG_CONFIG_PATH"
)

if(APPLE)
  set(FINAL_COMMAND "${FINAL_COMMAND}
export DYLD_LIBRARY_PATH=${CMAKE_INSTALL_PREFIX}/lib:$DYLD_LIBRARY_PATH"
  )
elseif(UNIX)
  set(FINAL_COMMAND "${FINAL_COMMAND}
export LD_LIBRARY_PATH=${CMAKE_INSTALL_PREFIX}/lib:$LD_LIBRARY_PATH"
  )
endif()

if(MC_RTC_SUPERBUILD_DEFAULT_PYTHON)
  set(FINAL_COMMAND
      "${FINAL_COMMAND}
export VIRTUAL_ENV=\"${MC_RTC_SUPERBUILD_PYTHON_VENV}\"
export PATH=\"${PYTHON_PREFIX_SCRIPTS}:${MC_RTC_SUPERBUILD_PYTHON_BIN}:$PATH\"
export PYTHONPATH=\"${EXTRA_PYTHONPATH}\${PYTHONPATH:+:$PYTHONPATH}\""
  )
endif()

if(WITH_ROS_SUPPORT)
  get_property(ID GLOBAL PROPERTY PREVIOUS_CATKIN_WORKSPACE)
  if(NOT "${ID}" STREQUAL "")
    get_property(DIR GLOBAL PROPERTY CATKIN_WORKSPACE_${ID}_DIR)
    if(ROS_IS_ROS2)
      set(ROS_SETUP_DIR "${DIR}/install")
      set(FINAL_COMMAND "${FINAL_COMMAND}
export ROS_LOCALHOST_ONLY=1"
      )
    else()
      set(ROS_SETUP_DIR "${DIR}/devel")
    endif()
    set(FINAL_COMMAND
        "${FINAL_COMMAND}
export ROS_PARALLEL_JOBS=\"$ENV{ROS_PARALLEL_JOBS}\"
if [ -n \"\${ZSH_VERSION:-}\" ]; then
  . \"${ROS_SETUP_DIR}/setup.zsh\"
elif [ -n \"\${BASH_VERSION:-}\" ]; then
  . \"${ROS_SETUP_DIR}/setup.bash\"
else
  . \"${ROS_SETUP_DIR}/setup.sh\"
fi
"
    )
  endif()
endif()

if(WIN32)
  if(MC_RTC_SUPERBUILD_SET_ENVIRONMENT)
    set(FINAL_MESSAGE
        "${FINAL_MESSAGE}

This has already been set in your environment. Please open a new shell for the change to take effect."
    )
  endif()
endif()

message("${FINAL_MESSAGE}")

configure_file(cmake/setup_mc_rtc.in.sh ${CMAKE_BINARY_DIR}/setup_mc_rtc.sh @ONLY)

install(FILES ${CMAKE_BINARY_DIR}/setup_mc_rtc.sh DESTINATION ${CMAKE_INSTALL_PREFIX})

# Show message at the end of install target
install(CODE "message(\"\")")
install(CODE "message(\"=======================\")")
install(CODE "message(\"** Installation done **\")")
install(CODE "message(\"=======================\")")
install(CODE "message(\"\")")
install(CODE "message(\"${FINAL_MESSAGE}\")")
