unset(MC_RTC_SUPERBUILD_DEFAULT_PYTHON CACHE)
find_program(
  MC_RTC_SUPERBUILD_PRE_COMMIT
  NAMES pre-commit
  HINTS "$ENV{HOME}/.local/bin"
)
if(EMSCRIPTEN)
  return()
endif()

find_program(
  MC_RTC_SUPERBUILD_UV
  NAMES uv
  HINTS "$ENV{HOME}/.local/bin"
)
if(NOT MC_RTC_SUPERBUILD_UV)
  message(
    FATAL_ERROR
      "uv is required. Run the platform bootstrap script or install uv from https://docs.astral.sh/uv/getting-started/installation/."
  )
endif()

set(MC_RTC_SUPERBUILD_BASE_PYTHON
    ""
    CACHE FILEPATH
          "Python 3 executable used to create the superbuild virtual environment"
)
set(BASE_PYTHON "${MC_RTC_SUPERBUILD_BASE_PYTHON}")
set(PYTHON_VENV_OPTIONS)
set(SUPERBUILD_NUMPY_REQUIREMENT numpy)
set(SUPERBUILD_MATPLOTLIB_REQUIREMENT matplotlib)
if(WITH_ROS_SUPPORT OR USE_MC_RTC_APT_MIRROR)
  list(APPEND PYTHON_VENV_OPTIONS --system-site-packages)
  if(CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux")
    if(EXISTS "/etc/debian_version")
      # The apt package's .pth file registers its own mpl_toolkits namespace.
      unset(SUPERBUILD_MATPLOTLIB_REQUIREMENT)
    endif()
    # Keep NumPy compatible with extensions built against the Ubuntu packages.
    if(DISTRO STREQUAL "jammy")
      set(SUPERBUILD_NUMPY_REQUIREMENT "numpy<1.25")
    elseif(DISTRO STREQUAL "noble")
      set(SUPERBUILD_NUMPY_REQUIREMENT "numpy<2")
    endif()
    if(BASE_PYTHON)
      file(REAL_PATH "${BASE_PYTHON}" BASE_PYTHON_REAL)
      file(REAL_PATH "/usr/bin/python3" DISTRO_PYTHON_REAL)
      if(NOT BASE_PYTHON_REAL STREQUAL DISTRO_PYTHON_REAL)
        message(
          FATAL_ERROR
            "ROS and apt-mirror builds require the distro Python (/usr/bin/python3)."
        )
      endif()
    endif()
    set(BASE_PYTHON "/usr/bin/python3")
  endif()
endif()
if(NOT BASE_PYTHON)
  execute_process(
    COMMAND "${MC_RTC_SUPERBUILD_UV}" python find --system --no-managed-python
            --no-python-downloads 3
    OUTPUT_VARIABLE BASE_PYTHON
    OUTPUT_STRIP_TRAILING_WHITESPACE COMMAND_ERROR_IS_FATAL ANY
  )
endif()
execute_process(
  COMMAND
    "${BASE_PYTHON}" -I -c
    "import sys; from pathlib import Path; assert sys.version_info.major == 3 and sys.prefix == sys.base_prefix, 'Expected a base Python 3 interpreter'; print(Path(sys.executable).resolve().as_posix())"
  OUTPUT_VARIABLE BASE_PYTHON_REAL
  OUTPUT_STRIP_TRAILING_WHITESPACE COMMAND_ERROR_IS_FATAL ANY
)

set(MC_RTC_SUPERBUILD_PYTHON_VENV
    ""
    CACHE PATH "Python virtual environment location (empty uses the install prefix)"
)
if(MC_RTC_SUPERBUILD_PYTHON_VENV STREQUAL "")
  set(MC_RTC_SUPERBUILD_PYTHON_VENV
      "${CMAKE_INSTALL_PREFIX}/lib/mc-rtc-superbuild/python-venv"
  )
endif()
if(WIN32)
  set(MC_RTC_SUPERBUILD_PYTHON_BIN "${MC_RTC_SUPERBUILD_PYTHON_VENV}/Scripts")
  set(MC_RTC_SUPERBUILD_DEFAULT_PYTHON "${MC_RTC_SUPERBUILD_PYTHON_BIN}/python.exe")
else()
  set(MC_RTC_SUPERBUILD_PYTHON_BIN "${MC_RTC_SUPERBUILD_PYTHON_VENV}/bin")
  set(MC_RTC_SUPERBUILD_DEFAULT_PYTHON "${MC_RTC_SUPERBUILD_PYTHON_BIN}/python3")
endif()
if(NOT EXISTS "${MC_RTC_SUPERBUILD_PYTHON_VENV}/pyvenv.cfg")
  execute_process(
    COMMAND
      "${MC_RTC_SUPERBUILD_UV}" venv --python "${BASE_PYTHON}" --no-python-downloads
      ${PYTHON_VENV_OPTIONS} "${MC_RTC_SUPERBUILD_PYTHON_VENV}" COMMAND_ERROR_IS_FATAL
      ANY
  )
endif()

execute_process(
  COMMAND
    "${MC_RTC_SUPERBUILD_DEFAULT_PYTHON}" -I -c
    "import sys; from pathlib import Path; print(Path(sys._base_executable).resolve().as_posix())"
  OUTPUT_VARIABLE VENV_BASE_PYTHON
  OUTPUT_STRIP_TRAILING_WHITESPACE
  RESULT_VARIABLE VENV_RESULT
)
file(STRINGS "${MC_RTC_SUPERBUILD_PYTHON_VENV}/pyvenv.cfg" VENV_SITE_PACKAGES
     REGEX "^include-system-site-packages = true$"
)
if(NOT VENV_RESULT STREQUAL "0"
   OR NOT VENV_BASE_PYTHON STREQUAL BASE_PYTHON_REAL
   OR (PYTHON_VENV_OPTIONS AND NOT VENV_SITE_PACKAGES)
   OR (NOT PYTHON_VENV_OPTIONS AND VENV_SITE_PACKAGES)
)
  message(
    FATAL_ERROR
      "Existing environment ${MC_RTC_SUPERBUILD_PYTHON_VENV} is incompatible with the selected Python or ROS/apt options. Select another environment or remove it and reconfigure."
  )
endif()
message(STATUS "Using superbuild Python: ${MC_RTC_SUPERBUILD_DEFAULT_PYTHON}")

set(SUPERBUILD_PYTHON_CMAKE_ARGS
    "-DPython_EXECUTABLE:FILEPATH=${MC_RTC_SUPERBUILD_DEFAULT_PYTHON}"
    "-DPython3_EXECUTABLE:FILEPATH=${MC_RTC_SUPERBUILD_DEFAULT_PYTHON}"
    "-DPYTHON_EXECUTABLE:FILEPATH=${MC_RTC_SUPERBUILD_DEFAULT_PYTHON}"
    "-DPYTHON_PGM:FILEPATH=${MC_RTC_SUPERBUILD_DEFAULT_PYTHON}"
)

function(InstallPythonDependencies)
  if(INSTALL_SYSTEM_DEPENDENCIES AND ARGC)
    execute_process(
      COMMAND "${MC_RTC_SUPERBUILD_UV}" pip install --no-python-downloads --python
              "${MC_RTC_SUPERBUILD_DEFAULT_PYTHON}" ${ARGV} COMMAND_ERROR_IS_FATAL ANY
    )
  endif()
endfunction()

if(NOT MC_RTC_SUPERBUILD_PRE_COMMIT AND INSTALL_SYSTEM_DEPENDENCIES)
  execute_process(
    COMMAND "${MC_RTC_SUPERBUILD_UV}" tool install --python "${BASE_PYTHON}"
            --no-python-downloads pre-commit COMMAND_ERROR_IS_FATAL ANY
  )
  execute_process(
    COMMAND "${MC_RTC_SUPERBUILD_UV}" tool dir --bin
    OUTPUT_VARIABLE UV_TOOL_BIN
    OUTPUT_STRIP_TRAILING_WHITESPACE COMMAND_ERROR_IS_FATAL ANY
  )
  find_program(
    MC_RTC_SUPERBUILD_PRE_COMMIT
    NAMES pre-commit
    PATHS "${UV_TOOL_BIN}"
    NO_DEFAULT_PATH REQUIRED
  )
endif()
