#pragma once

#include <QObject>
#include <QQmlEngine>
#include <QSet>
#include <QString>
#include <QTimer>
#include <QUrl>

class QJSEngine;

namespace mixxx {
namespace qml {

/// Tracks played for more than a share of their length (thresholdPercent of
/// the duration, counted in time actually played, so seeking to the end
/// doesn't count), like the played tracks of a player. A track is known by
/// the location of its file, so it is marked in every playlist, crate and
/// source that lists it, including Rekordbox drives. The marks are cleared
/// when Mixxx starts, unless keepBetweenSessions is set.
class QmlPlayedTracks : public QObject {
    Q_OBJECT
    Q_PROPERTY(int thresholdPercent READ thresholdPercent WRITE setThresholdPercent NOTIFY
                    thresholdPercentChanged)
    Q_PROPERTY(bool keepBetweenSessions READ keepBetweenSessions WRITE
                    setKeepBetweenSessions NOTIFY keepBetweenSessionsChanged)
    Q_PROPERTY(int count READ count NOTIFY changed)
    QML_NAMED_ELEMENT(PlayedTracks)
    QML_SINGLETON

  public:
    static QmlPlayedTracks* instance();
    static QmlPlayedTracks* create(QQmlEngine* pQmlEngine, QJSEngine* pJsEngine);

    bool contains(const QString& location) const {
        return !location.isEmpty() && m_locations.contains(location);
    }
    Q_INVOKABLE bool isPlayed(const QUrl& fileUrl) const;
    /// Forgets all marks
    Q_INVOKABLE void clear();

    int thresholdPercent() const;
    void setThresholdPercent(int percent);
    bool keepBetweenSessions() const;
    void setKeepBetweenSessions(bool keep);
    int count() const {
        return static_cast<int>(m_locations.size());
    }

  signals:
    void changed();
    void thresholdPercentChanged();
    void keepBetweenSessionsChanged();

  private:
    explicit QmlPlayedTracks(QObject* pParent);
    void poll();
    void mark(const QString& location);
    void load();
    void save() const;
    QString filePath() const;

    struct Deck {
        QString location;
        double playedSeconds = 0.0;
    };
    Deck m_decks[4];
    QSet<QString> m_locations;
    QTimer m_timer;
    bool m_loaded = false;
};

} // namespace qml
} // namespace mixxx
