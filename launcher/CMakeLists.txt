cmake_minimum_required(VERSION 3.20)
project(gh3_launcher C RC)
add_executable(gh3_launcher WIN32 launcher.c launcher.rc)
target_compile_definitions(gh3_launcher PRIVATE UNICODE _UNICODE)
target_link_libraries(gh3_launcher PRIVATE shell32 comdlg32)
set_target_properties(gh3_launcher PROPERTIES OUTPUT_NAME "GH3 Brazucas" MSVC_RUNTIME_LIBRARY MultiThreaded)
if(MINGW)
    target_link_options(gh3_launcher PRIVATE -municode) # wWinMain entry point
endif()
