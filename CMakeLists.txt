cmake_minimum_required(VERSION 3.20)
project(Whiteout LANGUAGES CXX)

if(NOT CMAKE_CURRENT_SOURCE_DIR STREQUAL CMAKE_CURRENT_BINARY_DIR)
    file(TOUCH "${CMAKE_CURRENT_BINARY_DIR}/.gdignore")
endif()

add_library(whiteout SHARED native/extension.cpp native/whiteout.cpp native/forest.cpp)
target_compile_features(whiteout PRIVATE cxx_std_20)
set_target_properties(whiteout PROPERTIES
    RUNTIME_OUTPUT_NAME whiteout_expedition
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/bin"
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/bin"
    ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}")
foreach(config DEBUG RELEASE RELWITHDEBINFO MINSIZEREL)
    set_target_properties(whiteout PROPERTIES
        RUNTIME_OUTPUT_DIRECTORY_${config} "${CMAKE_CURRENT_SOURCE_DIR}/bin"
        LIBRARY_OUTPUT_DIRECTORY_${config} "${CMAKE_CURRENT_SOURCE_DIR}/bin"
        ARCHIVE_OUTPUT_DIRECTORY_${config} "${CMAKE_CURRENT_BINARY_DIR}")
endforeach()

if(MSVC)
    target_compile_options(whiteout PRIVATE /W4 /utf-8)
    set_property(TARGET whiteout PROPERTY MSVC_RUNTIME_LIBRARY "MultiThreaded")
else()
    target_compile_options(whiteout PRIVATE -Wall -Wextra -Wpedantic)
endif()
