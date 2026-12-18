set(BREW_DEPENDENCIES
    coreutils
    pkg-config
    gnu-sed
    wget
    cmake
    doxygen
    libtool
    tinyxml2
    geos
    boost
    eigen
    nanomsg
    yaml-cpp
    qt
    qwt
    pyqt
    gcc
    spdlog
    ninja
    git
    libnotify
)
if(BUILD_BENCHMARKS)
  list(APPEND BREW_DEPENDENCIES google-benchmark)
endif()
set(PYTHON_DEPENDENCIES
    coverage
    nose
    pytest
    matplotlib
    cython
    numpy
    scipy
)
if(WITH_ROS_SUPPORT AND NOT DEFINED ENV{ROS_DISTRO})
  message(
    FATAL_ERROR
      "ROS support is enabled but ROS_DISTRO is not set. Please source the setup before continuing or disable ROS support."
  )
endif()

if(INSTALL_SYSTEM_DEPENDENCIES)
  find_program(BREW brew)
  if(NOT BREW)
    execute_process(
      COMMAND
        /bin/bash -c /bin/bash -c
        "\"$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\""
    )
    find_program(BREW brew)
    if(NOT BREW)
      message(
        FATAL_ERROR
          "Installation of Homebrew failed, check the output above or install Homebrew yourself: https://brew.sh/"
      )
    endif()
  endif()
  execute_process(COMMAND ${BREW} update)
  execute_process(COMMAND ${BREW} pin cmake)
  execute_process(COMMAND ${BREW} install ${BREW_DEPENDENCIES})
  execute_process(COMMAND ${BREW} upgrade ${BREW_DEPENDENCIES})
  execute_process(COMMAND ${BREW} unpin cmake)
  # Temporary fix for the macOS setup on github actions
  execute_process(COMMAND brew unlink gfortran)
  execute_process(COMMAND brew link gfortran)
  if(PYTHON_BINDING)
    InstallPythonDependencies(${PYTHON_DEPENDENCIES})
  endif()
endif()
