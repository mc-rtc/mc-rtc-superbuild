set(ROS_DISTRO noetic)
set(ROS_WORKSPACE_INSTALL_PYTHON_DESTINATION "lib/python3/dist-packages")
set(APT_DEPENDENCIES
    curl
    wget
    cmake
    build-essential
    gfortran
    doxygen
    cython3
    python3-nose
    python3-pytest
    python3-numpy
    python3-coverage
    python3-setuptools
    libeigen3-dev
    doxygen
    doxygen-latex
    libboost-all-dev
    libtinyxml2-dev
    libgeos++-dev
    libnanomsg-dev
    libyaml-cpp-dev
    libltdl-dev
    qt5-default
    libqwt-qt5-dev
    python3-matplotlib
    python3-pyqt5
    libspdlog-dev
    ninja-build
    python-is-python3
    libnotify-dev
    python3-git
)
if(BUILD_BENCHMARKS)
  list(APPEND APT_DEPENDENCIES libbenchmark-dev)
endif()

include(${CMAKE_CURRENT_LIST_DIR}/mc-rtc-mirror.cmake)
