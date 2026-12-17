# See flutter_inappwebview issue #2733. Remove this patch once the locked
# plugin releases its dispatcher queue on the platform thread.
set(webview_target flutter_inappwebview_windows_plugin)
get_target_property(webview_source_dir ${webview_target} SOURCE_DIR)
file(STRINGS "${webview_source_dir}/../pubspec.yaml" webview_version
  REGEX "^version: 0\\.7\\.0-beta\\.3$")
if(NOT webview_version)
  message(FATAL_ERROR
    "Recheck the Windows WebView shutdown patch for the new plugin version.")
endif()

find_package(Git REQUIRED)
set(webview_patch "${CMAKE_CURRENT_LIST_DIR}/inappwebview-0.7.0-beta.3.patch")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${webview_patch}")
# Recompile the plugin when the patch changes header layouts.
file(SHA256 "${webview_patch}" webview_patch_hash)
string(SUBSTRING "${webview_patch_hash}" 0 12 webview_patch_id)
set(patched_webview_dir "${CMAKE_CURRENT_BINARY_DIR}/patched_webview_${webview_patch_id}")
file(COPY "${webview_source_dir}/" DESTINATION "${patched_webview_dir}")
execute_process(
  COMMAND "${CMAKE_COMMAND}" -E env
    "GIT_CEILING_DIRECTORIES=${CMAKE_CURRENT_BINARY_DIR}"
    "${GIT_EXECUTABLE}" apply --ignore-whitespace "${webview_patch}"
  WORKING_DIRECTORY "${patched_webview_dir}"
  RESULT_VARIABLE webview_patch_result
  ERROR_VARIABLE webview_patch_error
)
if(NOT webview_patch_result STREQUAL "0")
  message(FATAL_ERROR "Cannot apply Windows WebView shutdown patch. ${webview_patch_error}")
endif()

get_target_property(webview_sources ${webview_target} SOURCES)
list(TRANSFORM webview_sources PREPEND "${patched_webview_dir}/")
set_target_properties(${webview_target} PROPERTIES
  SOURCES "${webview_sources}"
  INTERFACE_INCLUDE_DIRECTORIES "${patched_webview_dir}/include")
target_compile_definitions(${BINARY_NAME} PRIVATE WALLET_WEBVIEW_SHUTDOWN)
