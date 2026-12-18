macro(detect_distro OUT_VAR)
  find_program(LSB_RELEASE lsb_release)
  if(NOT LSB_RELEASE)
    message(FATAL_ERROR "lsb_release must be installed before running this script")
  endif()
  execute_process(
    COMMAND lsb_release -sc
    OUTPUT_VARIABLE ${OUT_VAR}
    OUTPUT_STRIP_TRAILING_WHITESPACE
  )
endmacro()

if(CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux")
  detect_distro(DISTRO)
endif()
