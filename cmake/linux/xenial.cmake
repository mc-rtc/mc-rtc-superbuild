set(ROS_DISTRO kinetic)
set(ROS_WORKSPACE_INSTALL_PYTHON_DESTINATION "lib/python2.7/dist-packages")
set(APT_DEPENDENCIES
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
    python3-git
    python3-pyqt5
    qt5-default
    libqwt-qt5-dev
    python3-matplotlib
    ninja-build
    libnotify-dev
)

function(mc_rtc_extra_steps)
  if(BUILD_BENCHMARKS)
    AddProject(
      google-benchmark
      GITHUB google/benchmark
      CMAKE_ARGS -DBENCHMARK_ENABLE_GTEST_TESTS:BOOL=OFF
      SKIP_TEST
    )
  endif()
endfunction()
