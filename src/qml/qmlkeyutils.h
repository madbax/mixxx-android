#pragma once

#include <QObject>
#include <QQmlEngine>
#include <QString>

#include "track/keyutils.h"

namespace mixxx {
namespace qml {

class QmlKeyUtils : public QObject {
    Q_OBJECT
    QML_NAMED_ELEMENT(KeyUtils)
    QML_SINGLETON

  public:
    explicit QmlKeyUtils(QObject* parent = nullptr);

    Q_INVOKABLE QString keyToString(double numericKey) const;
    Q_INVOKABLE QString keyToString(double numericKey, double notationValue) const;
    Q_INVOKABLE int keyToOpenKeyNumber(double numericKey) const;
    Q_INVOKABLE double scaleKeySteps(double numericKey, int steps) const;
    Q_INVOKABLE bool keyIsValid(double numericKey) const;
    /// How well a track key (as shown, in any notation) mixes with a deck
    /// key (the numeric value of [ChannelN],visual_key): 2 the same key,
    /// 1 a neighbour on the wheel (±1, or the relative major/minor), 0 else.
    Q_INVOKABLE int harmonicMatch(double deckNumericKey, const QString& trackKeyText) const;

    static QmlKeyUtils* create(QQmlEngine* pQmlEngine, QJSEngine* pJsEngine);
};

} // namespace qml
} // namespace mixxx
