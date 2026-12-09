cmake_minimum_required(VERSION 3.24)
project(cefclient_external NONE)
include(ExternalProject)
option(__REACTOS__ "Target Windows XP/ReactOS" OFF)
if(__REACTOS__)
    add_custom_target(cefclient_build
        COMMAND "${CMAKE_COMMAND}" -E echo "Skipping CEF: the prebuilt SDK does not support XP/ReactOS")
    return()
endif()
enable_language(C)
if(NOT WIN32 OR NOT MSVC OR CMAKE_CONFIGURATION_TYPES)
    message(FATAL_ERROR "CEF requires Windows MSVC and a single-configuration generator")
endif()
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release CACHE STRING "CEF SDK configuration" FORCE)
endif()
if(NOT CMAKE_BUILD_TYPE MATCHES "^(Debug|Release)$")
    message(FATAL_ERROR "CEF supplies Debug and Release SDKs")
endif()
if(CMAKE_C_COMPILER_ARCHITECTURE_ID STREQUAL "ARM64")
    set(architecture ARM64)
elseif(CMAKE_SIZEOF_VOID_P EQUAL 8)
    set(architecture x64)
else()
    message(FATAL_ERROR "CEF supplies Windows x64 and ARM64 SDKs")
endif()
# Keep the existing SDK pin and its published architecture-specific checksums.
set(CEF_VERSION "109.1.13+g18f6895+chromium-109.0.5414.87")
set(CEF_SHA1_X64 "3c4c025052cd14167e2289c6248302cb0cbc45bd")
set(CEF_SHA1_ARM64 "792e35caa8a32d0c4f4f0c33ed447535020d62db")
get_filename_component(operating_system "${CMAKE_CURRENT_LIST_DIR}/../../../../operating_system" ABSOLUTE)
if(DEFINED EXTERNAL_BUILD_HEADER_STORAGE_ROOT)
    set(default_storage "${EXTERNAL_BUILD_HEADER_STORAGE_ROOT}")
else()
    set(default_storage "${operating_system}/storage-windows")
endif()
set(EXTERNAL_BUILD_ROOT "${operating_system}/external_build" CACHE PATH "Shared external-build workspace")
set(CEF_STORAGE_ROOT "${default_storage}" CACHE PATH "Shared Windows artifact storage")
set(CEF_CACHE_ROOT "${EXTERNAL_BUILD_ROOT}/cefclient" CACHE PATH "Verified SDK and wrapper cache")
set(CEF_SDK_ROOT "" CACHE PATH "Already extracted version-matched CEF SDK")
set(CEF_PLATFORM_TOOLSET v145 CACHE STRING "Visual Studio toolset for the CEF wrapper")
set(CEFCLIENT_SOURCE_DIR "${CMAKE_CURRENT_LIST_DIR}" CACHE PATH "Local CEF installer source")
set(CEFCLIENT_INSTALL_DIR "${CMAKE_CURRENT_BINARY_DIR}/install" CACHE PATH "Installed CEF SDK")
find_program(POWERSHELL_EXECUTABLE NAMES powershell.exe)
if(NOT POWERSHELL_EXECUTABLE)
    message(FATAL_ERROR "MISSING_DEPENDENCY:powershell\nWindows PowerShell is required by the existing SDK installer")
endif()
set(sdk "${CEFCLIENT_INSTALL_DIR}/${architecture}/${CMAKE_BUILD_TYPE}")
file(MAKE_DIRECTORY "${sdk}/include")
add_library(libcef SHARED IMPORTED GLOBAL)
set_target_properties(libcef PROPERTIES IMPORTED_IMPLIB "${sdk}/library/libcef.lib"
    IMPORTED_LOCATION "${sdk}/binary/libcef.dll" INTERFACE_INCLUDE_DIRECTORIES "${sdk}")
add_library(libcef_dll_wrapper STATIC IMPORTED GLOBAL)
set_target_properties(libcef_dll_wrapper PROPERTIES IMPORTED_LOCATION "${sdk}/library/libcef_dll_wrapper.lib"
    INTERFACE_LINK_LIBRARIES libcef)
add_library(CEF::CEF ALIAS libcef)
add_library(CEF::Wrapper ALIAS libcef_dll_wrapper)
set(settings "${CMAKE_CURRENT_BINARY_DIR}/cefclient-settings.cmake")
set(settings_content "# Generated CEF settings\n")
foreach(name IN ITEMS CMAKE_COMMAND CMAKE_BUILD_TYPE POWERSHELL_EXECUTABLE
        CEF_SDK_ROOT CEF_CACHE_ROOT CEF_PLATFORM_TOOLSET CEFCLIENT_INSTALL_DIR architecture)
    string(APPEND settings_content "set(${name} [==[${${name}}]==])\n")
endforeach()
file(CONFIGURE OUTPUT "${settings}" CONTENT "${settings_content}" @ONLY)
ExternalProject_Add(cefclient_build SOURCE_DIR "${CEFCLIENT_SOURCE_DIR}"
    DOWNLOAD_COMMAND ""
    PREFIX "${EXTERNAL_BUILD_ROOT}/.build/cefclient/msvc/${architecture}/${CMAKE_BUILD_TYPE}"
    CONFIGURE_COMMAND "${CMAKE_COMMAND}" "-DSETTINGS_FILE=${settings}" -DPHASE=configure
        -P "${CMAKE_CURRENT_LIST_DIR}/configure.cmake"
    BUILD_COMMAND "${CMAKE_COMMAND}" "-DSETTINGS_FILE=${settings}" -DPHASE=build
        -P "${CMAKE_CURRENT_LIST_DIR}/configure.cmake"
    INSTALL_COMMAND "${CMAKE_COMMAND}" "-DSETTINGS_FILE=${settings}" -DPHASE=install
        -P "${CMAKE_CURRENT_LIST_DIR}/configure.cmake"
    BUILD_BYPRODUCTS "${sdk}/library/libcef.lib" "${sdk}/binary/libcef.dll"
        "${sdk}/library/libcef_dll_wrapper.lib"
    LOG_BUILD ON LOG_OUTPUT_ON_FAILURE ON)
ExternalProject_Add_StepDependencies(cefclient_build configure "${settings}"
    "${CMAKE_CURRENT_LIST_DIR}/configure.cmake" "${CMAKE_CURRENT_LIST_DIR}/setup.ps1")
ExternalProject_Add_Step(cefclient_build stage_outputs
    COMMAND "${CMAKE_COMMAND}" "-DCEF_SDK=${sdk}"
        "-DCEF_STORAGE=${CEF_STORAGE_ROOT}/${architecture}/${CMAKE_BUILD_TYPE}"
        -P "${CMAKE_CURRENT_LIST_DIR}/stage-outputs.cmake"
    DEPENDEES install ALWAYS TRUE COMMENT "Staging CEF SDK and runtime resources")
add_dependencies(libcef cefclient_build)
add_dependencies(libcef_dll_wrapper cefclient_build)
