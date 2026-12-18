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
option(CYTHON_USE_CCACHE "Use CCache for Cython compilation" ON)
option(PYTHON_BINDING "Generate Python binding" ON)
option(WITH_MC_LOG_UI "Install standalone mc_log_ui with the Python bindings" ON)
option(NANOBIND_BINDINGS "Generate nanobind binding" ${PYTHON_BINDING})
foreach(OPTION PYTHON_BINDING_FORCE_PYTHON2 PYTHON_BINDING_BUILD_PYTHON2_AND_PYTHON3
               PYTHON_BINDING_USER_INSTALL
)
  if(${OPTION})
    message(
      FATAL_ERROR
        "${OPTION} is no longer supported. Use Python 3 and a writable CMAKE_INSTALL_PREFIX; remove ${OPTION} from the build cache with -U${OPTION}."
    )
  endif()
endforeach()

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
         "-DCMAKE_C_COMPILER_LAUNCHER=${CMAKE_C_COMPILER_LAUNCHER}"
    )
  endif()
  if(DEFINED CMAKE_CXX_COMPILER_LAUNCHER)
    string(REPLACE ";" "$<SEMICOLON>" CMAKE_CXX_COMPILER_LAUNCHER
                   "${CMAKE_CXX_COMPILER_LAUNCHER}"
    )
    list(PREPEND ${BUILD_ARGS}
         "-DCMAKE_CXX_COMPILER_LAUNCHER=${CMAKE_CXX_COMPILER_LAUNCHER}"
    )
  endif()
  if(DEFINED CMAKE_C_FLAGS AND NOT "${CMAKE_C_FLAGS}" STREQUAL "")
    string(REPLACE ";" "$<SEMICOLON>" CMAKE_C_FLAGS "${CMAKE_C_FLAGS}")
    list(PREPEND ${BUILD_ARGS} "-DCMAKE_C_FLAGS=${CMAKE_C_FLAGS}")
  endif()
  if(DEFINED CMAKE_CXX_FLAGS AND NOT "${CMAKE_CXX_FLAGS}" STREQUAL "")
    string(REPLACE ";" "$<SEMICOLON>" CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS}")
    list(PREPEND ${BUILD_ARGS} "-DCMAKE_CXX_FLAGS=${CMAKE_CXX_FLAGS}")
  endif()
  if(DEFINED CYTHON_C_COMPILER_LAUNCHER AND NOT "${CYTHON_C_COMPILER_LAUNCHER}"
                                            STREQUAL ""
  )
    string(REPLACE ";" "$<SEMICOLON>" CYTHON_C_COMPILER_LAUNCHER
                   "${CYTHON_C_COMPILER_LAUNCHER}"
    )
    list(PREPEND ${BUILD_ARGS}
         "-DCYTHON_C_COMPILER_LAUNCHER=${CYTHON_C_COMPILER_LAUNCHER}"
    )
  endif()
  if(DEFINED CYTHON_CXX_COMPILER_LAUNCHER AND NOT "${CYTHON_CXX_COMPILER_LAUNCHER}"
                                              STREQUAL ""
  )
    string(REPLACE ";" "$<SEMICOLON>" CYTHON_CXX_COMPILER_LAUNCHER
                   "${CYTHON_CXX_COMPILER_LAUNCHER}"
    )
    list(PREPEND ${BUILD_ARGS}
         "-DCYTHON_CXX_COMPILER_LAUNCHER=${CYTHON_CXX_COMPILER_LAUNCHER}"
    )
  endif()
  set(${BUILD_ARGS}
      "${${BUILD_ARGS}}"
      PARENT_SCOPE
  )
endfunction()
