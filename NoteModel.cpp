#include "NoteModel.h"
#include <QDebug>
#include <QSqlDatabase>
#include <QSqlQuery>
#include <QSqlError>
#include <QStandardPaths>
#include <QDir>

NoteModel::NoteModel(QObject *parent)
    : QAbstractListModel(parent)
{
    // 1. Initialize Database
    const QString dbPath = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(dbPath);

    QSqlDatabase db = QSqlDatabase::addDatabase("QSQLITE");
    db.setDatabaseName(dbPath + "/quick_note.db");

    if (!db.open()) {
        qCritical() << "Error opening database:" << db.lastError().text();
    } else {
        QSqlQuery query;
        query.exec("CREATE TABLE IF NOT EXISTS notes (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, body TEXT)");
        loadFromDatabase();
    }
}

// --- CORE MAPPING LOGIC ---

int NoteModel::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid()) return 0;
    // Return only the count of FILTERED items
    return m_filteredIndices.size();
}

QVariant NoteModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() >= m_filteredIndices.size())
        return QVariant();

    // TRANSLATE: View Index -> Real Index
    int realIndex = m_filteredIndices[index.row()];
    const Note &note = m_notes[realIndex];

    if (role == TitleRole) return note.title;
    if (role == BodyRole) return note.body;

    return QVariant();
}

QHash<int, QByteArray> NoteModel::roleNames() const
{
    QHash<int, QByteArray> roles;
    roles[TitleRole] = "title";
    roles[BodyRole] = "body";
    return roles;
}

// --- SEARCH IMPLEMENTATION ---

void NoteModel::applyFilter(const QString &searchText)
{
    beginResetModel(); // Tell QML "Everything changed"

    m_currentSearchText = searchText;
    m_filteredIndices.clear();

    if (searchText.isEmpty()) {
        // If empty, show everything
        for (int i = 0; i < m_notes.size(); ++i) {
            m_filteredIndices.append(i);
        }
    } else {
        // MANUAL ITERATION LOOP
        for (int i = 0; i < m_notes.size(); ++i) {
            if (m_notes[i].title.contains(searchText, Qt::CaseInsensitive)) {
                m_filteredIndices.append(i);
            }
        }
    }

    endResetModel();
}

// --- CRUD OPERATIONS ---

void NoteModel::addNote(const QString &title, const QString &body)
{
    // 1. Database Insert
    QSqlQuery query;
    query.prepare("INSERT INTO notes (title, body) VALUES (:title, :body)");
    query.bindValue(":title", title);
    query.bindValue(":body", body);
    query.exec();
    int newId = query.lastInsertId().toInt();

    // 2. Add to Actual Data
    m_notes.prepend({newId, title, body});

    // 3. Re-apply filter to update view (so the new note appears if it matches)
    applyFilter(m_currentSearchText);
}

void NoteModel::updateNote(int viewIndex, const QString &title, const QString &body)
{
    if (viewIndex < 0 || viewIndex >= m_filteredIndices.size()) return;

    // TRANSLATE
    int realIndex = m_filteredIndices[viewIndex];
    Note &note = m_notes[realIndex];

    // 1. Update Memory
    note.title = title;
    note.body = body;

    // 2. Update Database
    QSqlQuery query;
    query.prepare("UPDATE notes SET title = :title, body = :body WHERE id = :id");
    query.bindValue(":title", title);
    query.bindValue(":body", body);
    query.bindValue(":id", note.id);
    query.exec();

    // 3. Signal Change (Optimized: No need to reset whole model if filter still matches)
    // But simplest crash-proof way is to re-filter in case title change hides it
    applyFilter(m_currentSearchText);
}

void NoteModel::removeNote(int viewIndex)
{
    if (viewIndex < 0 || viewIndex >= m_filteredIndices.size()) return;

    // TRANSLATE
    int realIndex = m_filteredIndices[viewIndex];
    int dbId = m_notes[realIndex].id;

    // 1. Remove from Database
    QSqlQuery query;
    query.prepare("DELETE FROM notes WHERE id = :id");
    query.bindValue(":id", dbId);
    query.exec();

    // 2. Remove from Actual Data
    m_notes.removeAt(realIndex);

    // 3. Re-calculate indices (Indices shifted, so we must rebuild filter)
    applyFilter(m_currentSearchText);
}

void NoteModel::loadFromDatabase()
{
    m_notes.clear();
    QSqlQuery query("SELECT * FROM notes ORDER BY id DESC");
    while (query.next()) {
        m_notes.append({
            query.value("id").toInt(),
            query.value("title").toString(),
            query.value("body").toString()
        });
    }
    // Initial filter setup (show all)
    applyFilter("");
}
