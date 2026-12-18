message(
  DEPRECATION
    "Ubuntu 22.04 (jammy) standard support ends in April 2027. Support for it will be dropped from mc-rtc-superbuild; please migrate to Ubuntu 24.04 or later."
)
set(ROS_DISTRO humble)
set(ROS_WORKSPACE_INSTALL_PYTHON_DESTINATION "lib/python3.10/site-packages")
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
    python-is-python3
    libnotify-dev
)
set(PYTHON_DEPENDENCIES
    # Match the nanobind version used by mc_rtc's embedded Python bindings.
    nanobind==2.10.2
    typing_extensions
    scikit-build-core
    sphinx
    sphinx-autoapi
    sphinx-book-theme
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

AddProject(
  geos-cpp-inline
  GITHUB isri-aist/geos-cpp-inline-deb
  GIT_TAG origin/main
  INSTALL_PREFIX /usr
  SKIP_TEST NO_SOURCE_MONITOR
  APT_PACKAGES libgeos++-inline-dev
)
list(APPEND GLOBAL_DEPENDS geos-cpp-inline)

include(${CMAKE_CURRENT_LIST_DIR}/mc-rtc-mirror.cmake)
