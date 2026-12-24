#include "qml/qmlkeyutils.h"

#include <QQmlEngine>
#include <cstdlib>

#include "moc_qmlkeyutils.cpp"
#include "track/keyutils.h"

namespace mixxx {
namespace qml {

QmlKeyUtils::QmlKeyUtils(QObject* parent)
        : QObject(parent) {
}

QString QmlKeyUtils::keyToString(double numericKey) const {
    const auto key = KeyUtils::keyFromNumericValue(numericKey);
    return KeyUtils::keyToString(key);
}

QString QmlKeyUtils::keyToString(double numericKey, double notationValue) const {
    const auto key = KeyUtils::keyFromNumericValue(numericKey);
    const auto notation = KeyUtils::keyNotationFromNumericValue(notationValue);
    return KeyUtils::keyToString(key, notation);
}

int QmlKeyUtils::keyToOpenKeyNumber(double numericKey) const {
    const auto key = KeyUtils::keyFromNumericValue(numericKey);
    return KeyUtils::keyToOpenKeyNumber(key);
}

double QmlKeyUtils::scaleKeySteps(double numericKey, int steps) const {
    const auto key = KeyUtils::keyFromNumericValue(numericKey);
    const auto scaledKey = KeyUtils::scaleKeySteps(key, steps);
    return KeyUtils::keyToNumericValue(scaledKey);
}

int QmlKeyUtils::harmonicMatch(double deckNumericKey, const QString& trackKeyText) const {
    const auto deckKey = KeyUtils::keyFromNumericValue(deckNumericKey);
    const auto trackKey = KeyUtils::guessKeyFromText(trackKeyText);
    if (deckKey == mixxx::track::io::key::INVALID ||
            trackKey == mixxx::track::io::key::INVALID) {
        return 0;
    }
    if (deckKey == trackKey) {
        return 2;
    }
    const int deckNumber = KeyUtils::keyToOpenKeyNumber(deckKey);
    const int trackNumber = KeyUtils::keyToOpenKeyNumber(trackKey);
    const bool sameMode = KeyUtils::keyIsMajor(deckKey) == KeyUtils::keyIsMajor(trackKey);
    const int distance = std::abs(deckNumber - trackNumber);
    if (sameMode && (distance == 1 || distance == 11)) {
        return 1;
    }
    if (!sameMode && distance == 0) {
        return 1;
    }
    return 0;
}

bool QmlKeyUtils::keyIsValid(double numericKey) const {
    const auto key = KeyUtils::keyFromNumericValue(numericKey);
    return key != mixxx::track::io::key::INVALID;
}

// static
QmlKeyUtils* QmlKeyUtils::create(QQmlEngine* pQmlEngine, [[maybe_unused]] QJSEngine* pJsEngine) {
    return new QmlKeyUtils(pQmlEngine);
}

} // namespace qml
} // namespace mixxx
