function(AddToPath DIR)
  if("$ENV{PATH}" MATCHES "${DIR}")
    return()
  endif()
  if(WIN32)
    set(ENV{PATH} "${DIR};$ENV{PATH}")
    if(MC_RTC_SUPERBUILD_SET_ENVIRONMENT)
      execute_process(
        COMMAND
          powershell -c
          "[System.Environment]::SetEnvironmentVariable('PATH', '${DIR};' + [System.Environment]::GetEnvironmentVariable('PATH', 'User'), 'User')"
          COMMAND_ERROR_IS_FATAL ANY
      )
      if(DEFINED ENV{GITHUB_ENV})
        file(APPEND "$ENV{GITHUB_ENV}" "PATH=$ENV{PATH}\n")
      endif()
    endif()
  else()
    set(ENV{PATH} "${DIR}:$ENV{PATH}")
  endif()
endfunction()

AddToPath("${CMAKE_INSTALL_PREFIX}/bin")
if(MC_RTC_SUPERBUILD_DEFAULT_PYTHON)
  execute_process(
    COMMAND
      "${MC_RTC_SUPERBUILD_DEFAULT_PYTHON}" -I -c
      "import sys, sysconfig; from pathlib import Path; print(';'.join((Path(sys.argv[1]) / Path(sysconfig.get_path(key)).relative_to(sysconfig.get_path('data'))).as_posix() for key in ('purelib', 'scripts')))"
      "${CMAKE_INSTALL_PREFIX}"
    OUTPUT_VARIABLE PYTHON_PREFIX_PATHS
    OUTPUT_STRIP_TRAILING_WHITESPACE COMMAND_ERROR_IS_FATAL ANY
  )
  list(GET PYTHON_PREFIX_PATHS 0 EXTRA_PYTHONPATH)
  list(GET PYTHON_PREFIX_PATHS 1 PYTHON_PREFIX_SCRIPTS)
  set(ENV{VIRTUAL_ENV} "${MC_RTC_SUPERBUILD_PYTHON_VENV}")
  if(WIN32)
    set(PATH_SEPARATOR ";")
    AddToPath("${PYTHON_PREFIX_SCRIPTS}")
    if(MC_RTC_SUPERBUILD_SET_ENVIRONMENT)
      execute_process(
        COMMAND
          powershell -c
          "[System.Environment]::SetEnvironmentVariable('PYTHONPATH', '${EXTRA_PYTHONPATH};' + [System.Environment]::GetEnvironmentVariable('PYTHONPATH', 'User'), 'User')"
          COMMAND_ERROR_IS_FATAL ANY
      )
    endif()
  else()
    set(PATH_SEPARATOR ":")
  endif()
  set(ENV{PATH} "${MC_RTC_SUPERBUILD_PYTHON_BIN}${PATH_SEPARATOR}$ENV{PATH}")
  if("$ENV{PYTHONPATH}" STREQUAL "")
    set(ENV{PYTHONPATH} "${EXTRA_PYTHONPATH}")
  elseif(NOT "$ENV{PYTHONPATH}" MATCHES "${EXTRA_PYTHONPATH}")
    set(ENV{PYTHONPATH} "${EXTRA_PYTHONPATH}${PATH_SEPARATOR}$ENV{PYTHONPATH}")
  endif()
  if(WIN32
     AND MC_RTC_SUPERBUILD_SET_ENVIRONMENT
     AND DEFINED ENV{GITHUB_ENV}
  )
    file(APPEND "$ENV{GITHUB_ENV}" "PYTHONPATH=$ENV{PYTHONPATH}\n")
  endif()
endif()

if(APPLE)
  if(NOT "$ENV{DYLD_LIBRARY_PATH}" MATCHES "${CMAKE_INSTALL_PREFIX}/lib")
    set(ENV{DYLD_LIBRARY_PATH} "${CMAKE_INSTALL_PREFIX}/lib:$ENV{DYLD_LIBRARY_PATH}")
  endif()
elseif(UNIX)
  if(NOT "$ENV{LD_LIBRARY_PATH}" MATCHES "${CMAKE_INSTALL_PREFIX}/lib")
    set(ENV{LD_LIBRARY_PATH} "${CMAKE_INSTALL_PREFIX}/lib:$ENV{LD_LIBRARY_PATH}")
  endif()
endif()
if(NOT "$ENV{PKG_CONFIG_PATH}" MATCHES "${CMAKE_INSTALL_PREFIX}/lib/pkgconfig")
  if(WIN32)
    set(PKG_CONFIG_PATH_SEP ";")
  else()
    set(PKG_CONFIG_PATH_SEP ":")
  endif()
  set(ENV{PKG_CONFIG_PATH}
      "${CMAKE_INSTALL_PREFIX}/lib/pkgconfig${PKG_CONFIG_PATH_SEP}$ENV{PKG_CONFIG_PATH}"
  )
endif()
