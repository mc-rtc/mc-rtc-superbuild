# Common options for all package

include(CMakeDependentOption)

# ######################################################################################
# -- General options -- #
# ######################################################################################
option(BUILD_BENCHMARKS "Build benchmarks" OFF)
option(INSTALL_SYSTEM_DEPENDENCIES "Install system dependencies" ON)
option(USE_SYSTEM_QHULL "Use the system-provided Qhull instead of the bundled version"
       ON
)
option(WITH_LSSOL "Enable LSSOL support" OFF)
# Default to ON on non-Apple Unix systems (such as Linux), and OFF elsewhere
if(UNIX AND NOT APPLE)
  set(WITH_ROS_SUPPORT_DEFAULT ON)
else()
  set(WITH_ROS_SUPPORT_DEFAULT OFF)
endif()
option(WITH_ROS_SUPPORT "Enable ROS support" ${WITH_ROS_SUPPORT_DEFAULT})

# Dependent option: enabled by default when WITH_ROS_SUPPORT is ON, and forced OFF when WITH_ROS_SUPPORT is OFF
cmake_dependent_option(
  WITH_MC_RTC_RVIZ_PANEL "Enable mc_rtc's rviz panel" ${WITH_ROS_SUPPORT_DEFAULT}
  "WITH_ROS_SUPPORT" OFF
)
option(INSTALL_DOCUMENTATION "Install documentation of the projects" OFF)
option(MC_RTC_SUPERBUILD_VERBOSE "Output more information at configuration time" OFF)
option(VERBOSE_TEST_OUTPUT "Output more information while running unit tests" OFF)

if(WIN32)
  option(MC_RTC_SUPERBUILD_SET_ENVIRONMENT
         "Allow mc-rtc-superbuild to manipulate the PATH variable" ON
  )
endif()

option(LINK_BUILD_AND_SRC "Create symbolic links to/from build and src folders" ON)
option(LINK_COMPILE_COMMANDS
       "Create a symbolic to compile_commands.json in the source folder" ON
)

set(BUILD_PARALLEL_JOBS
    0
    CACHE
      INTEGER
      "Number of parallel jobs to use when building. If 0, ommit option (Ninja: unlimited, make: 1)"
)

# ######################################################################################
# -- Python bindings -- #
# ######################################################################################
set(PYTHON_BINDING_DEFAULT ON)
set(PYTHON_BINDING_FORCE_PYTHON3_DEFAULT ON)
option(CYTHON_USE_CCACHE "Use CCache for Cython compilation" ON)

find_program(MC_RTC_SUPERBUILD_DEFAULT_PYTHON python3)
if(NOT MC_RTC_SUPERBUILD_DEFAULT_PYTHON)
  set(PYTHON_BINDING_FORCE_PYTHON3_DEFAULT OFF)
  find_program(MC_RTC_SUPERBUILD_DEFAULT_PYTHON python)
  if(NOT MC_RTC_SUPERBUILD_DEFAULT_PYTHON)
    set(PYTHON_BINDING_DEFAULT OFF)
  endif()
endif()

if(MC_RTC_SUPERBUILD_DEFAULT_PYTHON)
  message("-- Use Python for install: ${MC_RTC_SUPERBUILD_DEFAULT_PYTHON}")
endif()

if(MC_RTC_SUPERBUILD_DEFAULT_PYTHON)
  execute_process(
    COMMAND ${MC_RTC_SUPERBUILD_DEFAULT_PYTHON} -m site --user-base
    OUTPUT_VARIABLE MC_RTC_SUPERBUILD_DEFAULT_PYTHON_USER_BASE
    OUTPUT_STRIP_TRAILING_WHITESPACE ERROR_QUIET
  )
  if(MC_RTC_SUPERBUILD_DEFAULT_PYTHON_USER_BASE STREQUAL "")
    message(
      FATAL_ERROR
        "Failed to find Python user base directory: ${MC_RTC_SUPERBUILD_DEFAULT_PYTHON}"
    )
  endif()
  if(WIN32)
    execute_process(
      COMMAND
        ${MC_RTC_SUPERBUILD_DEFAULT_PYTHON} -c
        "import sys; print(\"{}{}\".format(sys.version_info.major, sys.version_info.minor));"
      OUTPUT_VARIABLE MC_RTC_SUPERBUILD_DEFAULT_PYTHON_VERSION
      OUTPUT_STRIP_TRAILING_WHITESPACE
    )
    set(MC_RTC_SUPERBUILD_DEFAULT_PYTHON_BIN_HINT
        "${MC_RTC_SUPERBUILD_DEFAULT_PYTHON_USER_BASE}/Python${MC_RTC_SUPERBUILD_DEFAULT_PYTHON_VERSION}/Scripts"
    )
  else()
    set(MC_RTC_SUPERBUILD_DEFAULT_PYTHON_BIN_HINT
        "${MC_RTC_SUPERBUILD_DEFAULT_PYTHON_USER_BASE}/bin"
    )
  endif()
  if(DISTRO STREQUAL "noble" OR DISTRO STREQUAL "resolute")
    # on ubuntu noble onwards, pip requires a virtualenv
    # detect if we are already in one and if not create one for mc-rtc

    # Check if we are already in a virtualenv
    execute_process(
      COMMAND
        python3 -c
        "import sys; exit(0) if (hasattr(sys, 'real_prefix') or (getattr(sys, 'base_prefix', sys.prefix) != sys.prefix)) else exit(1)"
      RESULT_VARIABLE IN_VENV # 0 if in venv, 1 otherwise
    )
    if(IN_VENV EQUAL 0)
      message(STATUS "Already in the expected Python virtualenv: $ENV{VIRTUAL_ENV}")
      set(MC_RTC_SUPERBUILD_DEFAULT_PYTHON
          "$ENV{VIRTUAL_ENV}/bin/python3"
          CACHE FILEPATH "Python interpreter used by the superbuild" FORCE
      )
    else()
      message(
        FATAL_ERROR
          "You must create or activate a python virtualenv first:

$ python3 -m venv --system-site-packages ~/.mc-rtc-venv

Note that --system-site-packages is required in order to access ros python packages

Then activate it with
$ source ~/.mc-rtc-venv/bin/activate
"
      )
    endif()
  endif()
  find_program(
    MC_RTC_SUPERBUILD_PRE_COMMIT
    NAMES pre-commit
    HINTS ${MC_RTC_SUPERBUILD_DEFAULT_PYTHON_BIN_HINT}
  )
  if(NOT MC_RTC_SUPERBUILD_PRE_COMMIT)
    # Install pre-commit with pip
    execute_process(
      COMMAND ${MC_RTC_SUPERBUILD_DEFAULT_PYTHON} -m pip install pre-commit
              COMMAND_ERROR_IS_FATAL ANY
    )
    find_program(
      MC_RTC_SUPERBUILD_PRE_COMMIT
      NAMES pre-commit
      HINTS ${MC_RTC_SUPERBUILD_DEFAULT_PYTHON_BIN_HINT}
    )
    if(NOT MC_RTC_SUPERBUILD_PRE_COMMIT)
      message(FATAL_ERROR "Failed to find pre-commit despite installing via pip?")
    endif()
  endif()
  message("-- Use pre-commit: ${MC_RTC_SUPERBUILD_PRE_COMMIT}")
endif()

option(PYTHON_BINDING "Generate Python binding" ${PYTHON_BINDING_DEFAULT})
option(WITH_MC_LOG_UI "Install standalone mc_log_ui with the Python bindings" ON)
option(NANOBIND_BINDINGS "Generate nanobind binding" ${PYTHON_BINDING_DEFAULT})
if(WIN32)
  set(PYTHON_BINDING_USER_INSTALL_DEFAULT ON)
else()
  set(PYTHON_BINDING_USER_INSTALL_DEFAULT OFF)
endif()
option(PYTHON_BINDING_USER_INSTALL "Install the Python binding in user space"
       ${PYTHON_BINDING_USER_INSTALL_DEFAULT}
)
option(PYTHON_BINDING_FORCE_PYTHON2 "Force usage of python2 instead of python"
       ${PYTHON_BINDING_FORCE_PYTHON2_DEFAULT}
)
option(PYTHON_BINDING_FORCE_PYTHON3 "Force usage of python3 instead of python"
       ${PYTHON_BINDING_FORCE_PYTHON3_DEFAULT}
)
set(PYTHON_BINDING_BUILD_PYTHON2_AND_PYTHON3_DEFAULT OFF)
option(PYTHON_BINDING_BUILD_PYTHON2_AND_PYTHON3 "Build Python 2 and Python 3 bindings"
       ${PYTHON_BINDING_BUILD_PYTHON2_AND_PYTHON3_DEFAULT}
)
if(${PYTHON_BINDING_FORCE_PYTHON2} AND ${PYTHON_BINDING_FORCE_PYTHON3})
  message(FATAL_ERROR "Cannot enforce Python 2 and Python 3 at the same time")
endif()

# ######################################################################################
# -- Clone destination -- #
# ######################################################################################
set(SOURCE_DESTINATION
    "${PROJECT_BINARY_DIR}/src"
    CACHE PATH "Where the source should be located"
)
if(NOT DEFINED PREVIOUS_SOURCE_DESTINATION)
  set(PREVIOUS_SOURCE_DESTINATION "${SOURCE_DESTINATION}")
endif()
if(EXISTS "${SOURCE_DESTINATION}"
   AND NOT EXISTS "${SOURCE_DESTINATION}/.mc-rtc-superbuild"
   AND NOT "${SOURCE_DESTINATION}" STREQUAL "${PREVIOUS_SOURCE_DESTINATION}"
)
  message(
    FATAL_ERROR
      "Cannot use ${SOURCE_DESTINATION} as SOURCE_DESTINATION. SOURCE_DESTINATION must be an empty folder or an existing superbuild folder"
  )
endif()
set(PREVIOUS_SOURCE_DESTINATION
    "${SOURCE_DESTINATION}"
    CACHE INTERNAL ""
)
set(SUPERBUILD_STAMP "${SOURCE_DESTINATION}/.mc-rtc-superbuild")
if(NOT EXISTS "${SUPERBUILD_STAMP}")
  add_custom_command(
    OUTPUT "${SUPERBUILD_STAMP}"
    COMMAND "${CMAKE_COMMAND}" -E make_directory "${SOURCE_DESTINATION}"
    COMMAND "${CMAKE_COMMAND}" -E touch "${SUPERBUILD_STAMP}"
    COMMAND "${CMAKE_COMMAND}" -E chdir "${SOURCE_DESTINATION}" git init
    COMMAND "${CMAKE_COMMAND}" -E chdir "${SOURCE_DESTINATION}" git add
            .mc-rtc-superbuild
    COMMAND "${CMAKE_COMMAND}" -E chdir "${SOURCE_DESTINATION}" git commit -m
            "Initial commit"
    COMMAND "${CMAKE_COMMAND}" -E touch "${SUPERBUILD_STAMP}"
  )
  add_custom_target(init-superbuild DEPENDS "${SUPERBUILD_STAMP}")
else()
  add_custom_target(init-superbuild)
endif()

# ######################################################################################
# -- Location of build -- #
# ######################################################################################
set(BUILD_DESTINATION
    "${PROJECT_BINARY_DIR}/build"
    CACHE PATH "Where the project should be built"
)

# ######################################################################################
# CMake argument utilities
# ######################################################################################

# Handle forwarding CMAKE_CXX_COMPILER_LAUNCHER and related variables Use this in any
# project that needs to use the same compiler launcher as the superbuild
function(handle_compiler_launcher BUILD_ARGS)
  if(DEFINED CMAKE_C_COMPILER_LAUNCHER)
    string(REPLACE ";" "$<SEMICOLON>" CMAKE_C_COMPILER_LAUNCHER
                   "${CMAKE_C_COMPILER_LAUNCHER}"
    )
    list(PREPEND ${BUILD_ARGS}
         -DCMAKE_C_COMPILER_LAUNCHER="${CMAKE_C_COMPILER_LAUNCHER}"
    )
  endif()
  if(DEFINED CMAKE_CXX_COMPILER_LAUNCHER)
    string(REPLACE ";" "$<SEMICOLON>" CMAKE_CXX_COMPILER_LAUNCHER
                   "${CMAKE_CXX_COMPILER_LAUNCHER}"
    )
    list(PREPEND ${BUILD_ARGS}
         -DCMAKE_CXX_COMPILER_LAUNCHER="${CMAKE_CXX_COMPILER_LAUNCHER}"
    )
  endif()
  if(DEFINED CMAKE_C_FLAGS AND NOT "${CMAKE_C_FLAGS}" STREQUAL "")
    string(REPLACE ";" "$<SEMICOLON>" CMAKE_C_FLAGS "${CMAKE_C_FLAGS}")
    list(PREPEND ${BUILD_ARGS} -DCMAKE_C_FLAGS="${CMAKE_C_FLAGS}")
  endif()
  if(DEFINED CMAKE_CXX_FLAGS AND NOT "${CMAKE_CXX_FLAGS}" STREQUAL "")
    string(REPLACE ";" "$<SEMICOLON>" CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS}")
    list(PREPEND ${BUILD_ARGS} -DCMAKE_CXX_FLAGS="${CMAKE_CXX_FLAGS}")
  endif()
  if(DEFINED CYTHON_C_COMPILER_LAUNCHER AND NOT "${CYTHON_C_COMPILER_LAUNCHER}"
                                            STREQUAL ""
  )
    string(REPLACE ";" "$<SEMICOLON>" CMAKE_CXX_FLAGS "${CYTHON_C_COMPILER_LAUNCHER}")
    list(PREPEND ${BUILD_ARGS}
         -DCYTHON_C_COMPILER_LAUNCHER="${CYTHON_C_COMPILER_LAUNCHER}"
    )
  endif()
  if(DEFINED CYTHON_CXX_COMPILER_LAUNCHER AND NOT "${CYTHON_CXX_COMPILER_LAUNCHER}"
                                              STREQUAL ""
  )
    string(REPLACE ";" "$<SEMICOLON>" CMAKE_CXX_FLAGS "${CYTHON_CXX_COMPILER_LAUNCHER}")
    list(PREPEND ${BUILD_ARGS}
         -DCYTHON_CXX_COMPILER_LAUNCHER="${CYTHON_CXX_COMPILER_LAUNCHER}"
    )
  endif()
  set(${BUILD_ARGS}
      "${${BUILD_ARGS}}"
      PARENT_SCOPE
  )
endfunction()
