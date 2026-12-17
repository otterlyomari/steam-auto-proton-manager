use cxx_qt_build::{CxxQtBuilder, QmlModule};

fn main() {
    CxxQtBuilder::new_qml_module(
        QmlModule::new("com.tidemere.steamautoproton").qml_file("qml/Main.qml"),
    )
    .qt_module("QuickControls2")
    .file("src/bridge.rs")
    .build();
}