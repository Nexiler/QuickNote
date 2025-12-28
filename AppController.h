#ifndef APPCONTROLLER_H
#define APPCONTROLLER_H

#include <QObject>
#include <QDebug>
#include <QSettings>

class AppController : public QObject
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.quicknote.controller")

    Q_PROPERTY(bool autoSave READ autoSave NOTIFY configChanged)
    Q_PROPERTY(bool silentMode READ silentMode NOTIFY configChanged)

public:
    explicit AppController(QObject *parent = nullptr) : QObject(parent) {
        loadConfig();
    }

    bool autoSave() const { return m_autoSave; }
    bool silentMode() const { return m_silentMode; }

public slots:
    void toggleWindow() { emit requestToggle(); }

    void reloadConfig() {
        qDebug() << "♻️ Reloading configuration...";
        loadConfig();
    }

signals:
    void requestToggle();
    void configChanged();

private:
    bool m_autoSave;
    bool m_silentMode; // New Property

    void loadConfig() {
        // Use INI format explicitly
        QSettings settings(QSettings::IniFormat, QSettings::UserScope, "QuickNote", "QuickNote");

        bool newAutoSave = settings.value("autosave", false).toBool();
        bool newSilentMode = settings.value("silentmode", false).toBool(); // Default is false (Ask user)

        if (m_autoSave != newAutoSave || m_silentMode != newSilentMode) {
            m_autoSave = newAutoSave;
            m_silentMode = newSilentMode;
            qDebug() << "⚙️ Config Loaded: autosave=" << m_autoSave << ", silentmode=" << m_silentMode;
            emit configChanged();
        }
    }
};

#endif // APPCONTROLLER_H
