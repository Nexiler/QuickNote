#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QtDBus/QDBusConnection>
#include <QtDBus/QDBusError>  // <--- ADDED THIS LINE TO FIX THE ERROR
#include <QDebug>
#include <QSortFilterProxyModel>
#include "AppController.h"
#include "NoteModel.h"

// Remove the _qs warning by using the namespace
using namespace Qt::StringLiterals;

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setQuitOnLastWindowClosed(false);

    app.setOrganizationName("QuickNote");
    app.setOrganizationDomain("quicknote.org");
    app.setApplicationName("QuickNote");
    // This maps to ~/.config/QuickNote/QuickNote.conf on Linux


    qDebug() << "--- STEP 1: STARTING APP ---";

    AppController controller;

    qDebug() << "--- STEP 2: REGISTERING SERVICE 'org.quicknote.service' ---";
    if (!QDBusConnection::sessionBus().registerService("org.quicknote.service")) {
        // Print the specific error from D-Bus
        qCritical() << "!!! FATAL ERROR: Could not register service !!!";
        qCritical() << "D-Bus Error:" << QDBusConnection::sessionBus().lastError().message();
        return -1;
    }

    qDebug() << "--- STEP 3: REGISTERING OBJECT ---";
    if (!QDBusConnection::sessionBus().registerObject("/", &controller, QDBusConnection::ExportAllSlots)) {
        qCritical() << "!!! FATAL ERROR: Could not register object !!!";
        return -1;
    }

    // Register the C++ Model type so QML can create it
    qmlRegisterType<NoteModel>("QuickNote.Data", 1, 0, "NoteModel");

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("appController", &controller);

    // NEW CORRECT LINE:
    // Notice the "/qt/qml" prefix which CMake adds automatically
    const QUrl url(u"qrc:/qt/qml/QuickNote/Main.qml"_s);

    qDebug() << "--- STEP 4: LOADING QML ---";
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated,
                     &app, [url](QObject *obj, const QUrl &objUrl) {
                         if (!obj && url == objUrl) {
                             qCritical() << "!!! FATAL ERROR: QML FAILED TO LOAD !!!";
                             qCritical() << "Check the Application Output above for syntax errors (red text).";
                             QCoreApplication::exit(-1);
                         }
                     }, Qt::QueuedConnection);

    engine.load(url);

    qDebug() << "--- STEP 5: RUNNING EVENT LOOP ---";
    return app.exec();
}
