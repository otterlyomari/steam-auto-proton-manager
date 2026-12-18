use cxx_qt_build::{CxxQtBuilder, QmlModule};
use std::path::PathBuf;
use std::process::Command;

fn qt_include_dir() -> String {
    for tool in ["qmake6", "qmake"] {
        if let Ok(out) = Command::new(tool).args(["-query", "QT_INSTALL_HEADERS"]).output() {
            if out.status.success() {
                let path = String::from_utf8_lossy(&out.stdout).trim().to_string();
                if !path.is_empty() {
                    return path;
                }
            }
        }
    }
    "/usr/include/qt6".to_string()
}

fn compile_icon_theme_helper() {
    println!("cargo:rerun-if-changed=src/icon_theme.cpp");
    println!("cargo:rerun-if-changed=icons/resources.qrc");
    println!("cargo:rerun-if-changed=icons/SmokedGlass/index.theme");

    let qt_inc = qt_include_dir();
    let mut build = cc::Build::new();
    build
        .cpp(true)
        .file("src/icon_theme.cpp")
        .include(&qt_inc)
        .include(format!("{qt_inc}/QtCore"))
        .include(format!("{qt_inc}/QtGui"))
        .flag_if_supported("-std=c++17");
    build.compile("sap_icon_theme");
}

fn main() {
    compile_icon_theme_helper();

    let out_dir = PathBuf::from(std::env::var("OUT_DIR").expect("OUT_DIR not set"));
    let icon_archive = out_dir.join("libsap_icon_theme.a");

    CxxQtBuilder::new_qml_module(
        QmlModule::new("com.tidemere.steamautoproton").qml_files([
            "qml/Main.qml",
            "qml/Theme.qml",
            "qml/LogsTab.qml",
            "qml/RulesTab.qml",
            "qml/ConfigTab.qml",
            "qml/SettingsDialog.qml",
            "qml/CreditsDialog.qml",
            "qml/ConfirmForceDialog.qml",
            "qml/DryRunPreviewWindow.qml",
            "qml/GlassButton.qml",
        ]),
    )
    .qt_module("QuickControls2")
    .file("src/bridge.rs")
    // Link the static archive inside CxxQtBuilder's CMake target if your version supports extra link libs;
    // otherwise cc::Build's cargo:rustc-link-lib emits it automatically for the Rust binary.
    .build();

    let _ = icon_archive;
}