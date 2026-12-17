if(WITH_ROS_SUPPORT)
  # catkin_make generates CMakeLists.txt with version 3.0. Kitware upgraded its
  # repository to cmake 4.0 which removes the support for cmake < 3.5 The option
  # -DCMAKE_POLICY_VERSION_MINIMUM=3.5 is a workaroound that forces the minimum cmake
  # version to 3.5

  CreateCatkinWorkspace(
    ID data_ws
    DIR "catkin_data_ws"
    CATKIN_MAKE
    CATKIN_BUILD_ARGS -DCATKIN_ENABLE_TESTING:BOOL=OFF
                      -DCMAKE_POLICY_VERSION_MINIMUM=3.5
  )

  if(NOT WITH_MC_RTC_RVIZ_PANEL)
    # Explicitely skip building the mc_rtc_ros package when WITH_MC_RTC_RVIZ_PANEL=OFF
    # e.g colcon build --packages-skip mc_rtc_rviz_panel mc_rtc_ticker
    # This prevents colcon from building the package if mc_rtc_ros was previously cloned (from a previous run with WITH_MC_RTC_RVIZ_PANEL=ON)
    set(COLCON_SKIP_PACKAGES "")
    list(APPEND COLCON_SKIP_PACKAGES "mc_rtc_rviz_panel")
    list(APPEND COLCON_SKIP_PACKAGES "mc_rtc_ticker")
  endif()
  CreateCatkinWorkspace(
    ID mc_rtc_ws
    DIR "catkin_ws"
    CATKIN_BUILD
    CATKIN_BUILD_ARGS -DCMAKE_POLICY_VERSION_MINIMUM=3.5 COLCON_SKIP_PACKAGES
                      ${COLCON_SKIP_PACKAGES}
    PARALLEL_JOBS 8
  )
endif()

AddProject(
  nanoeigenpy
  GITHUB Simple-Robotics/nanoeigenpy
  GIT_TAG origin/main
)

AddProject(
  ndcurves
  GITHUB loco-3d/ndcurves
  GIT_TAG v2.0.0
  CMAKE_ARGS -DBUILD_PYTHON_INTERFACE:BOOL=OFF -DCURVES_WITH_PINOCCHIO_SUPPORT:BOOL=OFF
  SKIP_TEST
  APT_PACKAGES libndcurves-dev
)

set(STATE_OBSERVATION_ARGS "")
if(DISTRO STREQUAL "resolute")
  # FIXME
  message(
    WARNING
      "Disabling state-observation unit tests for 'resolute' as they are failing. See https://github.com/jrl-umi3218/state-observation/issues/30"
  )
  set(STATE_OBSERVATION_ARGS "-DBUILD_TESTING:BOOL=OFF")
endif()
AddProject(
  state-observation
  GITHUB jrl-umi3218/state-observation
  GIT_TAG origin/master
  CMAKE_ARGS -DBUILD_STATE_OBSERVATION_TOOLS:BOOL=OFF ${STATE_OBSERVATION_ARGS}
  APT_PACKAGES libstate-observation-dev
)

AddProject(
  SpaceVecAlg
  GITHUB jrl-umi3218/SpaceVecAlg
  GIT_TAG origin/nix-nanobind
  CMAKE_ARGS -DPYTHON_BINDING=ON
  DEPENDS nanoeigenpy
  APT_PACKAGES libspacevecalg-dev python-spacevecalg python3-spacevecalg
)

AddProject(
  sch-core
  # GITHUB jrl-umi3218/sch-core
  # GIT_TAG origin/master
  GITHUB arntanguy/sch-core
  GIT_TAG origin/v2
  APT_PACKAGES libsch-core-dev
)

set(QHULL_DEPENDS "")
set(QHULL_CMAKE_ARGS "-DUSE_SYSTEM_QHULL=${USE_SYSTEM_QHULL}")
set(MESH_SAMPLING_APT_DEPENDENCIES libgtest-dev libassimp-dev)
if(USE_SYSTEM_QHULL)
  list(APPEND MESH_SAMPLING_APT_DEPENDENCIES libqhull-dev)
endif()
if(NOT USE_SYSTEM_QHULL)
  # Needed if building in C++20
  AddProject(
    qhull
    GITHUB qhull/qhull
    GIT_TAG d1c2fc0caa5f644f3a0f220290d4a868c68ed4f6
    CMAKE_ARGS -DCMAKE_CXX_STANDARD_REQUIRED=ON -DBUILD_SHARED_LIBS=ON
                                                -DBUILD_STATIC_LIBS=ON
  )
  set(QHULL_DEPENDS qhull)
  list(APPEND QHULL_CMAKE_ARGS "-DQHULL_ROOT=${CMAKE_INSTALL_PREFIX}"
       "-DQhull_DIR=${CMAKE_INSTALL_PREFIX}/lib/cmake/Qhull"
  )
endif()

if(USE_SYSTEM_QHULL)
  if(DISTRO STREQUAL "jammy"
     OR DISTRO STREQUAL "noble"
     OR DISTRO STREQUAL "resolute"
  )
    set(MESH_SAMPLING_ARGS "-DUSE_LEGACY_QHULL_STREAM=ON")
  else()
    set(MESH_SAMPLING_ARGS "-DUSE_LEGACY_QHULL_STREAM=OFF")
  endif()
else()
  set(MESH_SAMPLING_ARGS "-DUSE_LEGACY_QHULL_STREAM=OFF")
endif()

AddProject(
  mesh-sampling
  GITHUB jrl-umi3218/mesh_sampling
  GIT_TAG origin/master
  APT_PACKAGES libmesh-sampling-dev
  APT_DEPENDENCIES ${MESH_SAMPLING_APT_DEPENDENCIES}
  CMAKE_ARGS ${MESH_SAMPLING_ARGS} ${QHULL_CMAKE_ARGS}
  DEPENDS ${QHULL_DEPENDS}
)

# Unused and still cython
# if(PYTHON_BINDING)
#   AddProject(
#     sch-core-python
#     GITHUB jrl-umi3218/sch-core-python
#     GIT_TAG origin/master
#     CMAKE_ARGS -DPIP_INSTALL_PREFIX=${CMAKE_INSTALL_PREFIX}
#     DEPENDS sch-core SpaceVecAlg
#     APT_PACKAGES python-sch-core python3-sch-core
#   )
# endif()

AddProject(
  RBDyn
  GITHUB jrl-umi3218/RBDyn
  GIT_TAG origin/nix-nanobind
  DEPENDS SpaceVecAlg
  APT_PACKAGES librbdyn-dev python-rbdyn python3-rbdyn
)

if(EMSCRIPTEN)
  set(USE_F2C_ARGS
      "-DUSE_F2C:BOOL=ON"
      "-DCMAKE_C_STANDARD_INCLUDE_DIRECTORIES=${CMAKE_INSTALL_PREFIX}/include"
  )
else()
  set(USE_F2C_ARGS "")
endif()

AddProject(
  eigen-qld
  # GITHUB jrl-umi3218/eigen-qld
  # GIT_TAG origin/master
  GITHUB arntanguy/eigen-qld
  GIT_TAG origin/v2
  NO_NINJA NO_COLOR
  CMAKE_ARGS ${USE_F2C_ARGS}
  APT_PACKAGES libeigen-qld-dev python-eigen-qld python3-eigen-qld
)

AddProject(
  eigen-quadprog
  # GITHUB jrl-umi3218/eigen-quadprog
  # GIT_TAG origin/master
  GITHUB arntanguy/eigen-quadprog
  GIT_TAG origin/v2
  NO_NINJA
  CMAKE_ARGS ${USE_F2C_ARGS}
  APT_PACKAGES libeigen-quadprog-dev
)

if(WITH_LSSOL)
  if(USE_MC_RTC_APT_MIRROR)
    message(WARNING "LSSOL will not be used by mc-rtc if mc-rtc apt packages are used")
  endif()
  AddProject(
    eigen-lssol
    GITE multi-contact/eigen-lssol
    GIT_TAG origin/master
    NO_NINJA
    CMAKE_ARGS ${USE_F2C_ARGS}
  )
endif()

set(Tasks_DEPENDS RBDyn eigen-qld sch-core)
if(WITH_LSSOL)
  list(APPEND Tasks_DEPENDS eigen-lssol)
endif()
# if(PYTHON_BINDING)
#   list(APPEND Tasks_DEPENDS sch-core-python)
# endif()
AddProject(
  Tasks
  GITHUB jrl-umi3218/Tasks
  GIT_TAG origin/master
  DEPENDS ${Tasks_DEPENDS}
  CMAKE_ARGS -DPYTHON_BINDING=OFF
  APT_PACKAGES libtasks-qld-dev python-tasks python3-tasks
)

AddProject(
  lexls
  GITHUB jrl-umi3218/lexls
  GIT_TAG origin/master
  CMAKE_ARGS -DINSTALL_PDF_DOCUMENTATION:BOOL=OFF -DINSTALL_HTML_DOCUMENTATION:BOOL=OFF
  APT_PACKAGES liblexls-dev
)

if(WITH_LSSOL)
  set(tvm_EXTRA_DEPENDS eigen-lssol)
else()
  set(tvm_EXTRA_DEPENDS)
endif()

AddProject(
  tvm
  GITHUB jrl-umi3218/tvm
  GIT_TAG origin/master
  DEPENDS eigen-qld eigen-quadprog lexls ${tvm_EXTRA_DEPENDS}
  CMAKE_ARGS -DTVM_WITH_QLD:BOOL=ON
             -DTVM_WITH_QUADPROG:BOOL=ON -DTVM_WITH_LEXLS:BOOL=ON
             -DTVM_WITH_ROBOT:BOOL=OFF -DTVM_THOROUGH_TESTING:BOOL=OFF
             -DTVM_WITH_LSSOL:BOOL=${WITH_LSSOL}
  APT_PACKAGES libtvm-dev
)

if(WITH_ROS_SUPPORT)
  set(MC_RTC_ROS_COMPAT_APT_DEPENDENCIES ros-${ROS_DISTRO}-ament-cmake
                                         ros-${ROS_DISTRO}-rclcpp
  )
  set(MC_RTC_ROS_COMPAT_APT_PACKAGES "ros-${ROS_DISTRO}-mc-rtc-ros-compat")
  set(MC_RTC_ROS_COMPAT_ARGS "")
else()
  set(MC_RTC_ROS_COMPAT_DEPENDS "")
  set(MC_RTC_ROS_COMPAT_ARGS "-DDISABLE_ROS=ON")
  set(MC_RTC_ROS_COMPAT_APT_PACKAGES "libmc-rtc-ros-compat-dev")
endif()
AddProject(
  mc_rtc_ros_compat
  GITHUB jrl-umi3218/mc_rtc_ros_compat
  GIT_TAG origin/main
  CMAKE_ARGS ${MC_RTC_ROS_COMPAT_ARGS}
  APT_PACKAGES ${MC_RTC_ROS_COMPAT_APT_PACKAGES}
  APT_DEPENDENCIES ${MC_RTC_ROS_COMPAT_APT_DEPENDENCIES}
)

if(NOT WITH_ROS_SUPPORT)
  set(MC_RTC_ROS_BRANCH origin/ROSFree)
else()
  set(MC_RTC_ROS_BRANCH origin/master)
endif()
AddCatkinProject(
  mc_rtc_data
  GITHUB jrl-umi3218/mc_rtc_data
  GIT_TAG ${MC_RTC_ROS_BRANCH}
  WORKSPACE data_ws
  APT_PACKAGES mc-rtc-data ros-${ROS_DISTRO}-mc-rtc-data
  CMAKE_ARGS ${MC_RTC_ROS_OPTION}
)

set(mc_rtc_DEPENDS
    tvm
    Tasks
    mc_rtc_data
    ndcurves
    state-observation
    mesh-sampling
    mc_rtc_ros_compat
)
list(APPEND mc_rtc_DEPENDS ${QHULL_DEPENDS})
set(mc_rtc_APT_PACKAGES libmc-rtc-dev mc-rtc-utils python-mc-rtc python3-mc-rtc)
if(WITH_ROS_SUPPORT)
  AddCatkinProject(
    mc_rtc_msgs
    GITHUB jrl-umi3218/mc_rtc_msgs
    GIT_TAG origin/master
    WORKSPACE data_ws
    APT_PACKAGES ros-${ROS_DISTRO}-mc-rtc-msgs ros-${ROS_DISTRO}-rosidl-adapter
                 python3-empy
  )
  list(APPEND mc_rtc_DEPENDS mc_rtc_msgs)
  list(APPEND mc_rtc_APT_PACKAGES ros-${ROS_DISTRO}-mc-rtc-plugin)
endif()

if(TARGET spdlog)
  list(APPEND mc_rtc_DEPENDS spdlog)
endif()
if(NOT DEFINED MC_LOG_UI_PYTHON_EXECUTABLE)
  set(MC_LOG_UI_PYTHON_EXECUTABLE ${MC_RTC_SUPERBUILD_DEFAULT_PYTHON})
endif()
if(WITH_ROS_SUPPORT)
  set(MC_RTC_ROS_OPTION "-DDISABLE_ROS=OFF")
else()
  set(MC_RTC_ROS_OPTION "-DDISABLE_ROS=ON")
endif()
if(EMSCRIPTEN)
  set(MC_RTC_EXTRA_OPTIONS
      -DMC_RTC_BUILD_STATIC=ON
      -DMC_RTC_DISABLE_NETWORK=ON
      -DMC_RTC_DISABLE_STACKTRACE=ON
      -DJVRC_DESCRIPTION_PATH=/assets/jvrc_description
      -DMC_ENV_DESCRIPTION_PATH=/assets/mc_env_description
      -DMC_INT_OBJ_DESCRIPTION_PATH=/assets/mc_int_obj_description
  )
else()
  set(MC_RTC_EXTRA_OPTIONS)
endif()
AddProject(
  mc_rtc
  GITHUB jrl-umi3218/mc_rtc
  GIT_TAG origin/topic/nanobind
  CMAKE_ARGS -DMC_LOG_UI_PYTHON_EXECUTABLE=${MC_LOG_UI_PYTHON_EXECUTABLE}
             ${MC_RTC_ROS_OPTION} ${MC_RTC_EXTRA_OPTIONS} ${QHULL_CMAKE_ARGS}
  DEPENDS ${mc_rtc_DEPENDS}
  APT_PACKAGES ${mc_rtc_APT_PACKAGES}
)

if(PYTHON_BINDING
   AND WITH_MC_LOG_UI
   AND NOT EMSCRIPTEN
   AND NOT USE_MC_RTC_APT_MIRROR
)
  InstallPythonDependencies(
    "setuptools>=61" wheel pyqt5 "${SUPERBUILD_NUMPY_REQUIREMENT}"
    ${SUPERBUILD_MATPLOTLIB_REQUIREMENT}
  )
  AddProject(
    mc_log_ui
    PYTHON_PACKAGE PIP_NO_DEPS
    GITHUB arntanguy/mc_log_ui
    GIT_TAG origin/cmeel
    DEPENDS mc_rtc
  )
endif()

if(WITH_ROS_SUPPORT)
  if(NOT WITH_MC_RTC_RVIZ_PANEL)
    # Retrieve the value of COLCON_SKIP_PACKAGES after the function call
    get_property(SKIP_PACKAGES GLOBAL PROPERTY COLCON_SKIP_PACKAGES)
    message(STATUS "after ColconSkipPackage, COLCON_SKIP_PACKAGES: ${SKIP_PACKAGES}")
  else()
    AddCatkinProject(
      mc_rtc_ros
      GITHUB jrl-umi3218/mc_rtc_ros
      GIT_TAG origin/master
      WORKSPACE mc_rtc_ws
      DEPENDS mc_rtc
      APT_PACKAGES ros-${ROS_DISTRO}-mc-rtc-plugin ros-${ROS_DISTRO}-mc-rtc-tools
    )
  endif()
endif()

set(MC_STATE_OBSERVATION_DEPENDS mc_rtc)
set(MC_STATE_OBSERVATION_OPTIONS "-DWITH_ROS_OBSERVERS=OFF")

if(WITH_ROS_SUPPORT)
  AddProject(
    gram_savitzky_golay
    GITHUB jrl-umi3218/gram_savitzky_golay
    GIT_TAG origin/master
    APT_PACKAGES libgram-savitzky-golay-dev
  )
  list(APPEND MC_STATE_OBSERVATION_DEPENDS gram_savitzky_golay)
  set(MC_STATE_OBSERVATION_OPTIONS "-DWITH_ROS_OBSERVERS=ON")
  AptInstall(ros-${ROS_DISTRO}-tf2-eigen)
endif()

AddProject(
  mc_state_observation
  GITHUB jrl-umi3218/mc_state_observation
  CMAKE_ARGS ${MC_STATE_OBSERVATION_OPTIONS}
  DEPENDS ${MC_STATE_OBSERVATION_DEPENDS}
  APT_PACKAGES mc-state-observation ros-${ROS_DISTRO}-mc-state-observation
)
