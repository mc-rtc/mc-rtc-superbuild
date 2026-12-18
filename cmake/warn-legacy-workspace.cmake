function(WarnLegacyWorkspace LEGACY_DIR COLCON_DIR)
  if(IS_DIRECTORY "${LEGACY_DIR}" AND IS_DIRECTORY "${COLCON_DIR}")
    message(
      WARNING
        "Both ${LEGACY_DIR} and ${COLCON_DIR} exist. Local changes in ${LEGACY_DIR} will not be reflected in ${COLCON_DIR}."
    )
  endif()
endfunction()
