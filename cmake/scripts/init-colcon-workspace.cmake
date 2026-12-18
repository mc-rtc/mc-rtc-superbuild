cmake_minimum_required(VERSION 3.20)

file(MAKE_DIRECTORY "${COLCON_DIR}/src")

if(LEGACY_DIR)
  include("${CMAKE_CURRENT_LIST_DIR}/../warn-legacy-workspace.cmake")
  warnlegacyworkspace("${LEGACY_DIR}" "${COLCON_DIR}")
endif()

if(NOT EXISTS "${COLCON_DIR}/.gitignore")
  file(
    WRITE "${COLCON_DIR}/.gitignore"
    "build/*
install/*
log/*
"
  )
endif()
