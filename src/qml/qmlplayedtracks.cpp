#include "qml/qmlplayedtracks.h"

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QTextStream>
#include <algorithm>
#include <cmath>

#include "control/controlobject.h"
#include "mixer/playerinfo.h"
#include "moc_qmlplayedtracks.cpp"
#include "qml/qmlconfigproxy.h"
#include "track/track.h"

namespace mixxx {
namespace qml {

namespace {

const QString kConfigGroup = QStringLiteral("[Library]");
const ConfigKey kThresholdKey(kConfigGroup, QStringLiteral("played_threshold_percent"));
const ConfigKey kKeepKey(kConfigGroup, QStringLiteral("played_keep_between_sessions"));
constexpr int kDefaultThresholdPercent = 50;
constexpr int kPollIntervalMs = 500;

QmlPlayedTracks* s_pInstance = nullptr;

} // namespace

// static
QmlPlayedTracks* QmlPlayedTracks::instance() {
    if (!s_pInstance) {
        s_pInstance = new QmlPlayedTracks(QCoreApplication::instance());
    }
    return s_pInstance;
}

// static
QmlPlayedTracks* QmlPlayedTracks::create(QQmlEngine*, QJSEngine*) {
    QmlPlayedTracks* pInstance = instance();
    QJSEngine::setObjectOwnership(pInstance, QJSEngine::CppOwnership);
    return pInstance;
}

QmlPlayedTracks::QmlPlayedTracks(QObject* pParent)
        : QObject(pParent) {
    m_timer.setInterval(kPollIntervalMs);
    connect(&m_timer, &QTimer::timeout, this, &QmlPlayedTracks::poll);
    m_timer.start();
}

QString QmlPlayedTracks::filePath() const {
    const UserSettingsPointer pConfig = QmlConfigProxy::get();
    if (!pConfig) {
        return {};
    }
    return QDir(pConfig->getSettingsPath()).filePath(QStringLiteral("played_tracks.txt"));
}

void QmlPlayedTracks::load() {
    if (m_loaded) {
        return;
    }
    const UserSettingsPointer pConfig = QmlConfigProxy::get();
    if (!pConfig) {
        return;
    }
    m_loaded = true;
    if (!keepBetweenSessions()) {
        // A new session: the marks of the last one go
        QFile::remove(filePath());
        return;
    }
    QFile file(filePath());
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return;
    }
    QTextStream stream(&file);
    while (!stream.atEnd()) {
        const QString line = stream.readLine();
        if (!line.isEmpty()) {
            m_locations.insert(line);
        }
    }
    if (!m_locations.isEmpty()) {
        emit changed();
    }
}

void QmlPlayedTracks::save() const {
    const QString path = filePath();
    if (path.isEmpty()) {
        return;
    }
    QFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate | QIODevice::Text)) {
        return;
    }
    QTextStream stream(&file);
    for (const QString& location : m_locations) {
        stream << location << '\n';
    }
}

bool QmlPlayedTracks::isPlayed(const QUrl& fileUrl) const {
    return contains(fileUrl.isLocalFile() ? fileUrl.toLocalFile() : fileUrl.toString());
}

void QmlPlayedTracks::clear() {
    for (Deck& deck : m_decks) {
        deck.playedSeconds = 0.0;
    }
    if (m_locations.isEmpty()) {
        return;
    }
    m_locations.clear();
    save();
    emit changed();
}

int QmlPlayedTracks::thresholdPercent() const {
    const UserSettingsPointer pConfig = QmlConfigProxy::get();
    if (!pConfig) {
        return kDefaultThresholdPercent;
    }
    return std::clamp(pConfig->getValue(kThresholdKey, kDefaultThresholdPercent), 1, 100);
}

void QmlPlayedTracks::setThresholdPercent(int percent) {
    const UserSettingsPointer pConfig = QmlConfigProxy::get();
    percent = std::clamp(percent, 1, 100);
    if (!pConfig || percent == thresholdPercent()) {
        return;
    }
    pConfig->setValue(kThresholdKey, percent);
    emit thresholdPercentChanged();
}

bool QmlPlayedTracks::keepBetweenSessions() const {
    const UserSettingsPointer pConfig = QmlConfigProxy::get();
    return pConfig ? pConfig->getValue(kKeepKey, false) : false;
}

void QmlPlayedTracks::setKeepBetweenSessions(bool keep) {
    const UserSettingsPointer pConfig = QmlConfigProxy::get();
    if (!pConfig || keep == keepBetweenSessions()) {
        return;
    }
    pConfig->setValue(kKeepKey, keep);
    if (keep) {
        save();
    }
    emit keepBetweenSessionsChanged();
}

void QmlPlayedTracks::mark(const QString& location) {
    if (location.isEmpty() || m_locations.contains(location)) {
        return;
    }
    m_locations.insert(location);
    // Kept in a file in any case, so the marks survive Android closing
    // Mixxx in the background; a new session clears it unless kept
    save();
    emit changed();
}

void QmlPlayedTracks::poll() {
    load();
    const double threshold = thresholdPercent() / 100.0;
    for (int i = 0; i < 4; ++i) {
        const QString group = QStringLiteral("[Channel%1]").arg(i + 1);
        Deck& deck = m_decks[i];
        const TrackPointer pTrack = PlayerInfo::instance().getTrackInfo(group);
        const QString location = pTrack ? pTrack->getLocation() : QString();
        if (location != deck.location) {
            // Another track: counting starts again
            deck.location = location;
            deck.playedSeconds = 0.0;
        }
        if (location.isEmpty() || m_locations.contains(location)) {
            continue;
        }
        if (ControlObject::get(ConfigKey(group, QStringLiteral("play"))) <= 0.0) {
            continue;
        }
        const double rate = std::fabs(ControlObject::get(
                ConfigKey(group, QStringLiteral("rate_ratio"))));
        deck.playedSeconds += kPollIntervalMs / 1000.0 * (rate > 0.0 ? rate : 1.0);
        const double duration = ControlObject::get(ConfigKey(group, QStringLiteral("duration")));
        if (duration > 0.0 && deck.playedSeconds >= duration * threshold) {
            mark(location);
        }
    }
}

} // namespace qml
} // namespace mixxx
