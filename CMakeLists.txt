cmake_minimum_required(VERSION 3.16)

project(QuickNote VERSION 0.1 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD_REQUIRED ON)

# CHANGE 1: Added "DBus" to the required components
find_package(Qt6 REQUIRED COMPONENTS Quick DBus Sql)


qt_standard_project_setup(REQUIRES 6.8)

qt_add_executable(appQuickNote
    main.cpp
    # CHANGE 2: Added the new Controller class file
    AppController.h
)

qt_add_qml_module(appQuickNote
    URI QuickNote
    VERSION 1.0
    QML_FILES
        Main.qml
        SOURCES NoteModel.h NoteModel.cpp
)

set_target_properties(appQuickNote PROPERTIES
    MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}
    MACOSX_BUNDLE TRUE
    WIN32_EXECUTABLE TRUE
)

target_link_libraries(appQuickNote
    PRIVATE Qt6::Quick
    # CHANGE 3: Link the DBus library so we can receive signals
    Qt6::DBus
    Qt6::Sql
)


include(GNUInstallDirs)
install(TARGETS appQuickNote
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)
