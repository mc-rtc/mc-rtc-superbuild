if(EXISTS ${PROJECT_SOURCE_DIR}/cmake/linux/${DISTRO}.cmake)
  include(${PROJECT_SOURCE_DIR}/cmake/linux/${DISTRO}.cmake)
else()
  message(
    FATAL_ERROR
      "Unsupported distribution ${DISTRO}. Supported Ubuntu releases: jammy (22.04, deprecated), noble (24.04), resolute (26.04)."
  )
endif()

if(NOT DEFINED USE_MC_RTC_APT_MIRROR)
  set(USE_MC_RTC_APT_MIRROR OFF)
endif()

if(WITH_ROS_SUPPORT
   AND NOT ROS_DISTRO
   AND NOT DEFINED ENV{ROS_DISTRO}
)
  message(
    FATAL_ERROR
      "Unknown ROS_DISTRO for ${DISTRO} and ROS environment has not been sourced."
  )
endif()

find_program(DPKG dpkg)
if(DPKG)
  if(INSTALL_SYSTEM_DEPENDENCIES AND NOT SUPERBUILD_MATPLOTLIB_REQUIREMENT)
    list(APPEND APT_DEPENDENCIES python3-matplotlib)
  endif()
  if(APT_DEPENDENCIES)
    list(APPEND APT_DEPENDENCIES curl git)
    AptInstall(${APT_DEPENDENCIES})
  endif()
endif()

if(COMMAND mc_rtc_extra_steps)
  mc_rtc_extra_steps()
endif()

InstallPythonDependencies(${PYTHON_DEPENDENCIES})

if(WITH_ROS_SUPPORT AND ROS_DISTRO)
  if(DPKG)
    set(ROS_APT_DEPENDENCIES
        ros-${ROS_DISTRO}-ros-base
        ros-${ROS_DISTRO}-tf2-ros
        ros-${ROS_DISTRO}-xacro
        python3-colcon-common-extensions
        python3-rosdep
        ros-${ROS_DISTRO}-rviz2
        ros-${ROS_DISTRO}-geometry-msgs
        ros-${ROS_DISTRO}-rosidl-default-generators
        ros-${ROS_DISTRO}-rosidl-default-runtime
        ros-${ROS_DISTRO}-rosidl-adapter
    )
    if(NOT EXISTS /etc/apt/sources.list.d/ros-latest.list
       AND NOT EXISTS /etc/apt/sources.list.d/ros2.sources
    )
      message(STATUS "Adding ROS APT mirror for your system")
      execute_process(
        COMMAND sudo ${CMAKE_COMMAND} -E make_directory /etc/apt/sources.list.d
        RESULT_VARIABLE BASH_FAILED
      )
      if(BASH_FAILED)
        message(FATAL_ERROR "Failed to create /etc/apt/sources.list.d")
      endif()
      execute_process(
        COMMAND
          bash -c
          "sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key -o /usr/share/keyrings/ros-archive-keyring.gpg"
        RESULT_VARIABLE BASH_FAILED
      )
      if(BASH_FAILED)
        message(FATAL_ERROR "Failed to add ROS signing key")
      endif()
      set(ROS_MIRROR
          "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu"
      )
      execute_process(
        COMMAND
          sudo bash -c
          "echo \"${ROS_MIRROR} ${DISTRO} main\" > /etc/apt/sources.list.d/ros-latest.list"
        RESULT_VARIABLE BASH_FAILED
      )
      if(BASH_FAILED)
        message(FATAL_ERROR "Failed to add ros-latest.list")
      endif()
    endif()
    AptInstall(${ROS_APT_DEPENDENCIES})
    if(NOT DEFINED ENV{ROS_DISTRO} OR "$ENV{ROS_DISTRO}" STREQUAL "")
      set(ENV{ROS_DISTRO} ${ROS_DISTRO})
      set(ENV{ROS_ETC_DIR} /opt/ros/${ROS_DISTRO}/etc/ros)
      set(ENV{ROS_ROOT} /opt/ros/${ROS_DISTRO}/share/ros)
    endif()
    # ROS packages are installed at the end of configuration, after these paths are set.
    if("$ENV{ROS_DISTRO}" STREQUAL "${ROS_DISTRO}")
      prependrosenvpath(PATH "/opt/ros/${ROS_DISTRO}/bin")
      prependrosenvpath(LD_LIBRARY_PATH "/opt/ros/${ROS_DISTRO}/lib/x86_64-linux-gnu")
      prependrosenvpath(LD_LIBRARY_PATH "/opt/ros/${ROS_DISTRO}/lib")
      execute_process(
        COMMAND "${MC_RTC_SUPERBUILD_DEFAULT_PYTHON}" -c
                "import sys; print(f'{sys.version_info[0]}.{sys.version_info[1]}')"
        OUTPUT_VARIABLE PYTHON_VERSION
        OUTPUT_STRIP_TRAILING_WHITESPACE COMMAND_ERROR_IS_FATAL ANY
      )
      set(ENV{ROS_PYTHON_VERSION} ${PYTHON_VERSION})
      AppendROSWorkspace(/opt/ros/${ROS_DISTRO} /opt/ros/${ROS_DISTRO}/share/)
    endif()
    if(NOT EXISTS /etc/ros/rosdep/sources.list.d/20-default.list)
      execute_process(COMMAND ${SUDO_CMD} rosdep init)
      execute_process(COMMAND rosdep update)
    endif()
  else()
    if(NOT DEFINED ENV{ROS_DISTRO})
      message(
        FATAL_ERROR
          "This script only knows how to install ROS on Debian derivatives, source your ROS setup before running CMake again."
      )
    endif()
  endif()
endif()
