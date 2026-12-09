include("${SETTINGS_FILE}")
if(PHASE STREQUAL "configure")
    if(NOT EXISTS "${CMAKE_CURRENT_LIST_DIR}/setup.ps1")
        message(FATAL_ERROR "CEF SDK installer is missing")
    endif()
elseif(PHASE STREQUAL "build")
    set(sdk_option "")
    if(CEF_SDK_ROOT)
        set(sdk_option -SdkRoot "${CEF_SDK_ROOT}")
    endif()
    # Preserve the existing installer during this repository migration.
    # No setup/selection logic is added to shell scripts here.
    execute_process(COMMAND "${POWERSHELL_EXECUTABLE}" -NoProfile -ExecutionPolicy Bypass
        -File "${CMAKE_CURRENT_LIST_DIR}/setup.ps1"
        -Configuration "${CMAKE_BUILD_TYPE}" -Architecture "${architecture}"
        -StorageRoot "${CEFCLIENT_INSTALL_DIR}" -ExternalBuildRoot "${CEF_CACHE_ROOT}"
        -CMakeExecutable "${CMAKE_COMMAND}" -PlatformToolset "${CEF_PLATFORM_TOOLSET}"
        ${sdk_option} -BuildWrapper COMMAND_ERROR_IS_FATAL ANY)
elseif(PHASE STREQUAL "install")
    foreach(required IN ITEMS binary/libcef.dll library/libcef.lib library/libcef_dll_wrapper.lib include/cef_version.h)
        if(NOT EXISTS "${CEFCLIENT_INSTALL_DIR}/${architecture}/${CMAKE_BUILD_TYPE}/${required}")
            message(FATAL_ERROR "CEF SDK did not provide ${required}")
        endif()
    endforeach()
else()
    message(FATAL_ERROR "Unknown PHASE: ${PHASE}")
endif()
