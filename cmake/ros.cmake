include("${CMAKE_CURRENT_LIST_DIR}/command-prefix.cmake")
include("${CMAKE_CURRENT_LIST_DIR}/warn-legacy-workspace.cmake")

set_property(GLOBAL PROPERTY COLCON_WORKSPACES)
set_property(GLOBAL PROPERTY PREVIOUS_COLCON_WORKSPACE)

function(PrependROSEnvPath VAR DIR)
  string(REPLACE ":" ";" PATH_ENTRIES "$ENV{${VAR}}")
  if(NOT DIR IN_LIST PATH_ENTRIES)
    set(ENV{${VAR}} "${DIR}:$ENV{${VAR}}")
  endif()
endfunction()

# A function to mimic source $WORKSPACE/devel/setup.bash in CMake
function(AppendROSWorkspace DEV_DIR SRC_DIR)
  if("$ENV{ROS_PARALLEL_JOBS}" STREQUAL "")
    include(ProcessorCount)
    ProcessorCount(N)
    set(ENV{ROS_PARALLEL_JOBS} "-j${N} -l${N}")
  endif()
  set(ENV{ROS_VERSION} "2")
  prependrosenvpath(AMENT_PREFIX_PATH "${DEV_DIR}")
  prependrosenvpath(COLCON_PREFIX_PATH "${DEV_DIR}")
  prependrosenvpath(
    PYTHONPATH "${DEV_DIR}/local/lib/python$ENV{ROS_PYTHON_VERSION}/dist-packages"
  )
  prependrosenvpath(CMAKE_PREFIX_PATH "${DEV_DIR}")
  if(APPLE)
    prependrosenvpath(DYLD_LIBRARY_PATH "${DEV_DIR}/lib")
  else()
    prependrosenvpath(LD_LIBRARY_PATH "${DEV_DIR}/lib")
  endif()
  prependrosenvpath(PYTHONPATH "${DEV_DIR}/${ROS_WORKSPACE_INSTALL_PYTHON_DESTINATION}")
endfunction()

# Creates a colcon workspace
#
# Options
# =======
#
# * ID <ID> Unique ID for the workspace, must follow the CMake's target naming rule
# * DIR <DIR> Folder where the workspace is created
# * LEGACY_DIR <DIR> Previous workspace to check for conflicting local changes
# * COLCON_BUILD_ARGS <args...> Extra CMake arguments passed to colcon build (--cmake-args)
# * COLCON_SKIP_PACKAGES <pkg1;pkg2...> List of packages to skip when building the workspace
# * PARALLEL_JOBS <num> number of parallel jobs to use when building this (0 lets Ninja decice, make will build on a single core)
#
function(CreateColconWorkspace)
  set(oneValueArgs ID DIR LEGACY_DIR PARALLEL_JOBS)
  set(multiValueArgs COLCON_BUILD_ARGS COLCON_SKIP_PACKAGES)
  cmake_parse_arguments(
    CC_WORKSPACE_ARGS "" "${oneValueArgs}" "${multiValueArgs}" ${ARGN}
  )
  if(NOT CC_WORKSPACE_ARGS_ID)
    message(FATAL_ERROR "[CreateColconWorkspace] ID is required")
  endif()
  set(ID "${CC_WORKSPACE_ARGS_ID}")
  if(NOT CC_WORKSPACE_ARGS_DIR)
    message(FATAL_ERROR "[CreateColconWorkspace] DIR is required")
  endif()
  if(IS_ABSOLUTE "${CC_WORKSPACE_ARGS_DIR}")
    message(
      FATAL_ERROR "[CreateColconWorkspace] DIR must be relative to SOURCE_DESTINATION"
    )
  endif()
  set(DIR "${SOURCE_DESTINATION}/${CC_WORKSPACE_ARGS_DIR}")
  set(LEGACY_DIR "")
  if(CC_WORKSPACE_ARGS_LEGACY_DIR)
    set(LEGACY_DIR "${SOURCE_DESTINATION}/${CC_WORKSPACE_ARGS_LEGACY_DIR}")
    warnlegacyworkspace("${LEGACY_DIR}" "${DIR}")
  endif()
  set(STAMP_DIR "${PROJECT_BINARY_DIR}/colcon-stamps/")
  GetCommandPrefix(COMMAND_PREFIX "${STAMP_DIR}/cmake-prefix.cmake")
  AppendROSWorkspace("${DIR}/install" "${DIR}/src")

  # Handle number of build cores
  set(EFFECTIVE_PARALLEL_JOBS 0)
  compute_effective_parallel_jobs(
    "${BUILD_PARALLEL_JOBS}" "${CC_WORKSPACE_ARGS_PARALLEL_JOBS}"
    EFFECTIVE_PARALLEL_JOBS
  )
  if(${EFFECTIVE_PARALLEL_JOBS} GREATER 0)
    list(APPEND COMMAND_PREFIX "MAKEFLAGS=-j${EFFECTIVE_PARALLEL_JOBS}")
  endif()

  file(MAKE_DIRECTORY "${STAMP_DIR}")
  set(STAMP_FILE "${STAMP_DIR}/${ID}.init.stamp")
  add_custom_command(
    OUTPUT "${STAMP_FILE}"
    COMMAND
      ${COMMAND_PREFIX} "${CMAKE_COMMAND}" "-DCOLCON_DIR=${DIR}"
      "-DLEGACY_DIR=${LEGACY_DIR}" -P
      "${CMAKE_CURRENT_FUNCTION_LIST_DIR}/scripts/init-colcon-workspace.cmake"
    COMMAND "${CMAKE_COMMAND}" -E touch "${STAMP_FILE}"
    COMMENT "Initializing colcon workspace in ${DIR}"
  )
  add_custom_target(colcon-init-${ID} DEPENDS "${STAMP_FILE}")
  get_property(PREVIOUS_WORKSPACE GLOBAL PROPERTY PREVIOUS_COLCON_WORKSPACE)
  if(NOT "${PREVIOUS_WORKSPACE}" STREQUAL "")
    add_dependencies(colcon-init-${ID} colcon-init-${PREVIOUS_WORKSPACE})
  endif()
  set_property(GLOBAL PROPERTY PREVIOUS_COLCON_WORKSPACE "${ID}")
  set_property(GLOBAL APPEND PROPERTY COLCON_WORKSPACES "${ID}")
  set_property(GLOBAL PROPERTY COLCON_WORKSPACE_${ID})
  set_property(GLOBAL PROPERTY COLCON_WORKSPACE_${ID}_DIR "${DIR}")
  set_property(GLOBAL PROPERTY COLCON_WORKSPACE_${ID}_IS_LEAF TRUE)

  list(PREPEND CC_WORKSPACE_ARGS_COLCON_BUILD_ARGS ${SUPERBUILD_PYTHON_CMAKE_ARGS})
  handle_compiler_launcher(CC_WORKSPACE_ARGS_COLCON_BUILD_ARGS)

  set(BUILD_COMMAND
      ${CMAKE_COMMAND} -E chdir ${DIR} ${COMMAND_PREFIX} colcon build --merge-install
      --executor sequential --packages-skip ${CC_WORKSPACE_ARGS_COLCON_SKIP_PACKAGES}
      --cmake-args -DCMAKE_BUILD_TYPE=$<CONFIG> -DCMAKE_EXPORT_COMPILE_COMMANDS:BOOL=ON
      ${CC_WORKSPACE_ARGS_COLCON_BUILD_ARGS}
  )
  set(STAMP_FILE "${STAMP_DIR}/${ID}.stamp")
  set_property(GLOBAL PROPERTY COLCON_WORKSPACE_${ID}_STAMP "${STAMP_FILE}")
  # create workspace-level symlink for compile_commands.json
  if(LINK_COMPILE_COMMANDS)
    set(OPTIONAL_LINK_COMPILE_COMMANDS
        ${CMAKE_COMMAND} -DSOURCE_DIR=${DIR} -DBINARY_DIR="${DIR}/build" -P
        ${CMAKE_CURRENT_FUNCTION_LIST_DIR}/scripts/link-compile-commands.cmake
    )
  else()
    set(OPTIONAL_LINK_COMPILE_COMMANDS "")
  endif()
  add_custom_command(
    OUTPUT "${STAMP_FILE}"
    COMMAND ${BUILD_COMMAND}
    COMMAND ${OPTIONAL_LINK_COMPILE_COMMANDS}
    COMMAND "${CMAKE_COMMAND}" -E touch "${STAMP_FILE}"
    COMMENT "Build colcon workspace ${ID} at ${DIR}"
    VERBATIM
  )
  add_custom_target(colcon-build-${ID} DEPENDS "${STAMP_FILE}")
  add_dependencies(colcon-build-${ID} colcon-init-${ID})

  add_custom_target(
    colcon-link-compile-commands-${ID}
    DEPENDS "${STAMP_FILE}"
    COMMAND echo "Finalizing colcon workspace ${ID}"
  )
  add_dependencies(colcon-link-compile-commands-${ID} colcon-build-${ID})
  cmake_language(
    EVAL CODE "
    cmake_language(DEFER CALL FinalizeColconWorkspace [[${ID}]])
  "
  )
endfunction()

# Deprecated alias of CreateColconWorkspace
function(CreateCatkinWorkspace)
  message(DEPRECATION "CreateCatkinWorkspace is deprecated, use CreateColconWorkspace")
  cmake_parse_arguments(ARGS "CATKIN_MAKE;CATKIN_BUILD" "" "CATKIN_BUILD_ARGS" ${ARGN})
  CreateColconWorkspace(
    ${ARGS_UNPARSED_ARGUMENTS} COLCON_BUILD_ARGS ${ARGS_CATKIN_BUILD_ARGS}
  )
endfunction()

function(EnsureValidColconWorkspace ID)
  get_property(COLCON_WORKSPACES GLOBAL PROPERTY COLCON_WORKSPACES)
  foreach(WKS ${COLCON_WORKSPACES})
    if(WKS STREQUAL ${ID})
      return()
    endif()
  endforeach()
  message(FATAL_ERROR "${ID} is not a valid colcon workspace id")
endfunction()

function(SetColconDependencies TARGET TARGET_DEPENDENCIES TARGET_WORKSPACE)
  get_property(COLCON_WORKSPACES GLOBAL PROPERTY COLCON_WORKSPACES)
  foreach(WKS ${COLCON_WORKSPACES})
    get_property(WKS_TARGETS GLOBAL PROPERTY COLCON_WORKSPACE_${WKS})
    foreach(TGT ${TARGET_DEPENDENCIES})
      list(FIND WKS_TARGETS "${TGT}" TMP)
      if(TMP GREATER_EQUAL 0 AND NOT "${WKS}" STREQUAL "${TARGET_WORKSPACE}")
        add_dependencies(${TARGET}-configure colcon-build-${WKS})
        set_property(GLOBAL PROPERTY COLCON_WORKSPACE_${WKS}_IS_LEAF FALSE)
      endif()
    endforeach()
  endforeach()
endfunction()

function(FinalizeColconWorkspace WKS)
  get_property(IS_LEAF GLOBAL PROPERTY COLCON_WORKSPACE_${WKS}_IS_LEAF)
  if(IS_LEAF)
    add_custom_target(force-colcon-build-${WKS} ALL)
    add_dependencies(force-colcon-build-${WKS} colcon-build-${WKS})
  endif()
endfunction()
