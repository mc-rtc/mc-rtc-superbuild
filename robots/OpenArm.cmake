option(WITH_OPENARM "Build OpenArm support" OFF)

if(NOT WITH_OPENARM)
  return()
endif()

if(NOT WITH_ROS_SUPPORT)
  message(FATAL_ERROR "ROS support is required to use the OpenArm robot")
endif()

AddColconProject(
  openarm_description
  GITHUB enactic/openarm_description
  GIT_TAG origin/main
  WORKSPACE data_ws
)

AddProject(
  mc_openarm
  GITHUB isri-aist/mc_openarm
  GIT_TAG origin/main
  DEPENDS openarm_description mc_rtc
)
