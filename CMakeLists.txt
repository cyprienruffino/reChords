cmake_minimum_required(VERSION 3.16)
project(rechords LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release)
endif()

# The backend, started by AppLoad as backend/entry
add_executable(entry backend/main.cpp backend/theory.cpp
    backend/handwriting/chordreader.cpp backend/handwriting/glyphnet.cpp)
target_include_directories(entry PRIVATE backend)
# The helpers' headers (pen_strokes.h...): the xochitl-helpers submodule
add_subdirectory(xochitl-helpers)
target_link_libraries(entry PRIVATE XochitlHelpers::backend)

# The frontend, packed into resources.rcc
if(NOT RCC_EXECUTABLE AND DEFINED ENV{RCC_EXECUTABLE})
    set(RCC_EXECUTABLE $ENV{RCC_EXECUTABLE})
endif()
find_program(RCC_EXECUTABLE NAMES rcc REQUIRED)
file(GLOB_RECURSE QML_FILES CONFIGURE_DEPENDS ${CMAKE_SOURCE_DIR}/ui/* ${CMAKE_SOURCE_DIR}/xochitl-helpers/qml/*)
add_custom_command(
    OUTPUT ${CMAKE_BINARY_DIR}/resources.rcc
    COMMAND ${RCC_EXECUTABLE} --binary -o ${CMAKE_BINARY_DIR}/resources.rcc ${CMAKE_SOURCE_DIR}/application.qrc
    DEPENDS ${CMAKE_SOURCE_DIR}/application.qrc ${QML_FILES}
)
add_custom_target(resources ALL DEPENDS ${CMAKE_BINARY_DIR}/resources.rcc)

# The AppLoad application directory: cmake --install <build> --prefix dist/rechords
install(TARGETS entry DESTINATION backend)
install(FILES manifest.json icon.png LICENSE ${CMAKE_BINARY_DIR}/resources.rcc DESTINATION .)
# The handwritten glyphs' network, from reScoreable
install(FILES data/glyphs.dat DESTINATION backend)

# Tests, on the PC: ctest --test-dir <build>
if(NOT CMAKE_CROSSCOMPILING)
    enable_testing()
    add_executable(theory_test tests/theory_test.cpp backend/theory.cpp)
    target_include_directories(theory_test PRIVATE backend)
    add_test(NAME theory COMMAND theory_test)
    add_executable(notereader_test tests/notereader_test.cpp backend/handwriting/chordreader.cpp)
    target_include_directories(notereader_test PRIVATE backend)
    add_test(NAME notereader COMMAND notereader_test)
endif()
