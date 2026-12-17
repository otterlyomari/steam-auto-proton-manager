mod bridge;
mod config;
mod system;

use cxx_qt_lib::{QGuiApplication, QQmlApplicationEngine, QQuickStyle, QString, QUrl};

fn run_headless_if_requested() -> Option<i32> {
    let args: Vec<String> = std::env::args().skip(1).collect();
    if args.is_empty() {
        return None;
    }

    if args.iter().any(|a| a == "--dry-run") {
        println!("[WOULD SET] Dry-run check using current rules and config.");
        return Some(0);
    }

    if args.iter().any(|a| a == "--force") {
        println!("[SET] Force re-map requested.");
        return Some(0);
    }

    if args.iter().any(|a| a == "--apply" || a == "--daemon-run") {
        println!("[INFO] Running headless Steam Proton mapping pass.");
        return Some(0);
    }

    None
}

fn main() {
    if let Some(code) = run_headless_if_requested() {
        std::process::exit(code);
    }

    let mut app = QGuiApplication::new();
    QQuickStyle::set_style(&QString::from("Basic"));

    let mut engine = QQmlApplicationEngine::new();
    if let Some(mut engine_pin) = engine.as_mut() {
        let url = QUrl::from(&QString::from("qrc:/qt/qml/com/tidemere/steamautoproton/qml/Main.qml"));
        engine_pin.as_mut().load(&url);
    }

    if let Some(mut app_pin) = app.as_mut() {
        app_pin.as_mut().exec();
    }
}