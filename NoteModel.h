#ifndef NOTEMODEL_H
#define NOTEMODEL_H

#include <QAbstractListModel>
#include <QObject>
#include <QList>
#include <QString>
#include <QVector>

struct Note {
    int id; // Database ID
    QString title;
    QString body;
};

class NoteModel : public QAbstractListModel
{
    Q_OBJECT

public:
    enum NoteRoles {
        TitleRole = Qt::UserRole + 1,
        BodyRole
    };

    explicit NoteModel(QObject *parent = nullptr);

    // QAbstractListModel interface
    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    // --- C++ ACTIONS ---
    Q_INVOKABLE void addNote(const QString &title, const QString &body);
    Q_INVOKABLE void updateNote(int viewIndex, const QString &title, const QString &body);
    Q_INVOKABLE void removeNote(int viewIndex);

    // --- THE NEW SEARCH FUNCTION ---
    Q_INVOKABLE void applyFilter(const QString &searchText);

private:
    void loadFromDatabase(); // Stub for your DB loading logic
    void saveToDatabase();   // Stub for your DB saving logic

    // 1. The ACTUAL Data
    QList<Note> m_notes;

    // 2. The MAPPING (Stores indices of visible notes)
    QVector<int> m_filteredIndices;

    // Helper to keep the filter active after updates
    QString m_currentSearchText;
};

#endif // NOTEMODEL_H
