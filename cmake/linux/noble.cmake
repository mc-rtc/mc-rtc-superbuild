set(ROS_IS_ROS2 ON)
set(ROS_DISTRO jazzy)
set(ROS_WORKSPACE_INSTALL_PYTHON_DESTINATION "lib/python3.12/site-packages")
set(APT_DEPENDENCIES
    curl
    wget
    cmake
    build-essential
    gfortran
    libeigen3-dev
    libboost-all-dev
    libtinyxml2-dev
    libgeos++-dev
    libnanomsg-dev
    libyaml-cpp-dev
    libltdl-dev
    libqwt-qt5-dev
    libspdlog-dev
    ninja-build
    libnotify-dev
)
set(PYTHON_DEPENDENCIES
    cython
    ${SUPERBUILD_NUMPY_REQUIREMENT}
    scipy
    coverage
    setuptools
    pytest
    pyqt5
    ${SUPERBUILD_MATPLOTLIB_REQUIREMENT}
    gitpython
)

if(BUILD_BENCHMARKS)
  list(APPEND APT_DEPENDENCIES libbenchmark-dev)
endif()
if(INSTALL_DOCUMENTATION)
  list(APPEND APT_DEPENDENCIES doxygen doxygen-latex)
endif()

include(${CMAKE_CURRENT_LIST_DIR}/mc-rtc-mirror.cmake)
