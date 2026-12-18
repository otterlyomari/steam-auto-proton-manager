mod backup;
mod bridge;
mod config;
mod engine;
mod mapper;
mod system;
mod vdf;

use config::{load_config, rules_from_config};
use engine::{
    RunOutcome, default_state_dir, default_steam_dir, drain_pending_if_steam_closed, run_engine,
};

unsafe extern "C" {
    fn sap_init_bundled_icon_theme();
}

fn init_icon_theme() {
    unsafe {
        sap_init_bundled_icon_theme();
    }
}

fn run_gui() {
    use cxx_qt_lib::{QGuiApplication, QQmlApplicationEngine, QString, QUrl};

    let mut app = QGuiApplication::new();
    init_icon_theme();

    let mut engine = QQmlApplicationEngine::new();

    if let Some(engine) = engine.as_mut() {
        let qml_url = QUrl::from(&QString::from(
            "qrc:/qt/qml/com/tidemere/steamautoproton/qml/Main.qml",
        ));
        engine.load(&qml_url);
    }

    if let Some(app) = app.as_mut() {
        app.exec();
    }
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let has_cli_flag = args.iter().any(|a| {
        matches!(
            a.as_str(),
            "--apply" | "--dry-run" | "--force" | "--drain" | "--live-write"
        )
    });

    if has_cli_flag {
        let cfg = load_config();
        let dry_run = args.iter().any(|a| a == "--dry-run");
        let force = args.iter().any(|a| a == "--force");
        let drain_only = args.iter().any(|a| a == "--drain");
        let live_write = args.iter().any(|a| a == "--live-write") || cfg.live_write;

        let steam_dir = default_steam_dir();
        let state_dir = default_state_dir();
        let rules = rules_from_config(&cfg);
        let max_backups = cfg.max_backups.max(1) as usize;

        let res = if drain_only {
            drain_pending_if_steam_closed(&steam_dir, &state_dir, max_backups).map(|opt| match opt {
                Some(n) => format!("[APPLIED] drained={n}"),
                None => "[INFO] No pending mappings to drain (or Steam still running).".into(),
            })
        } else {
            run_engine(
                &steam_dir,
                None,
                &state_dir,
                max_backups,
                &rules,
                dry_run,
                live_write,
                force,
            )
            .map(|outcome| match outcome {
                RunOutcome::DryRun {
                    would_set,
                    keep,
                    skip,
                } => {
                    format!("[WOULD SET] would_set={would_set} keep={keep} skip={skip}")
                }
                RunOutcome::Staged {
                    staged,
                    keep,
                    skip,
                } => {
                    format!("[STAGED] pending={staged} keep={keep} skip={skip}")
                }
                RunOutcome::Applied {
                    set,
                    drained,
                    keep,
                    skip,
                } => {
                    format!("[APPLIED] set={set} drained={drained} keep={keep} skip={skip}")
                }
            })
        };

        match res {
            Ok(msg) => {
                println!("{msg}");
                std::process::exit(0);
            }
            Err(err) => {
                eprintln!("[ERR] {err}");
                std::process::exit(1);
            }
        }
    }

    run_gui();
}