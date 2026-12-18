// src/icon_theme.cpp
#include <QFile>
#include <QIcon>
#include <QStringList>

extern "C" void sap_init_bundled_icon_theme() {
    if (!QFile::exists(QStringLiteral(":/icons/SmokedGlass/index.theme"))) {
        return;
    }
    QStringList paths = QIcon::themeSearchPaths();
    if (!paths.contains(QStringLiteral(":/icons"))) {
        paths.prepend(QStringLiteral(":/icons"));
        QIcon::setThemeSearchPaths(paths);
    }
    QIcon::setThemeName(QStringLiteral("SmokedGlass"));
}