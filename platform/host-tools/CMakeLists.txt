# Linux build of what needs no game files: the x86 to C++ recompiler (xbe_recomp), grid_patch and the host tests.
# scripts/setup-linux.sh configures it. The Windows equivalent of the tests is "cmake --preset tests".
cmake_minimum_required(VERSION 3.25)
project(TrueCrimeNYCHostTools C CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
get_filename_component(REPO "${CMAKE_CURRENT_SOURCE_DIR}/../.." ABSOLUTE)

find_package(SDL3 CONFIG REQUIRED)

# same versions as sdk/cmake/XbeRecomp.cmake
include(FetchContent)
set(ZYDIS_BUILD_TOOLS OFF CACHE BOOL "" FORCE)
set(ZYDIS_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
set(ZYDIS_BUILD_DOXYGEN OFF CACHE BOOL "" FORCE)
FetchContent_Declare(zydis GIT_REPOSITORY https://github.com/zyantific/zydis.git GIT_TAG v4.1.1 GIT_SHALLOW TRUE)
FetchContent_Declare(tomlplusplus GIT_REPOSITORY https://github.com/marzer/tomlplusplus.git GIT_TAG v3.4.0 GIT_SHALLOW TRUE)
FetchContent_MakeAvailable(zydis tomlplusplus)

file(GLOB RECOMP_SRC CONFIGURE_DEPENDS "${REPO}/sdk/tools/recomp/*.cpp")
add_executable(xbe_recomp ${RECOMP_SRC})
target_include_directories(xbe_recomp PRIVATE "${REPO}/sdk/runtime" "${REPO}/sdk/tools/recomp")
target_link_libraries(xbe_recomp PRIVATE Zydis tomlplusplus::tomlplusplus)

add_executable(grid_patch "${REPO}/sdk/tools/grid_patch/main.cpp")
target_include_directories(grid_patch PRIVATE "${REPO}/sdk/runtime")

set(TCNYC_REPO "${REPO}")
if(TARGET SDL3::SDL3-static)
    set(TCNYC_TEST_SDL SDL3::SDL3-static)
else()
    set(TCNYC_TEST_SDL SDL3::SDL3)
endif()
include("${REPO}/tests/HostTests.cmake")
