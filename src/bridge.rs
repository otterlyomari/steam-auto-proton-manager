use crate::config::{load_config, save_config};
use crate::engine::{
    default_state_dir, detect_steam_paths, drain_pending_if_steam_closed, run_engine,
};
use crate::config::rules_from_config;
use crate::system::{
    LogFilterRules, is_steam_running, parse_journal_logs, run_script_flag, trigger_service,
    watcher_status,
};
use std::path::PathBuf;
use std::pin::Pin;

fn logs_closed_marker_path() -> Option<PathBuf> {
    std::env::var_os("HOME")
        .map(|home| PathBuf::from(home).join(".local/state/steam-auto-proton-qt/logs_closed"))
}

fn set_logs_closed_persisted(closed: bool) {
    let Some(path) = logs_closed_marker_path() else {
        return;
    };
    if closed {
        if let Some(parent) = path.parent() {
            let _ = std::fs::create_dir_all(parent);
        }
        let _ = std::fs::write(&path, b"1\n");
    } else {
        let _ = std::fs::remove_file(&path);
    }
}

fn is_logs_closed_persisted() -> bool {
    logs_closed_marker_path()
        .map(|p| p.exists())
        .unwrap_or(false)
}

#[cxx_qt::bridge]
pub mod proton_bridge {
    unsafe extern "C++Qt" {
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;

        include!("cxx-qt-lib/qvector.h");
        type QVector_QString = cxx_qt_lib::QVector<QString>;
    }

    #[auto_cxx_name]
    unsafe extern "RustQt" {
        #[qobject]
        #[qml_element]
        #[qproperty(QString, status_text)]
        #[qproperty(QString, summary_text)]
        #[qproperty(QString, last_action_output)]
        #[qproperty(QString, theme_name)]
        #[qproperty(QString, font_family)]
        #[qproperty(i32, font_size)]
        #[qproperty(bool, dyslexia_friendly)]
        #[qproperty(bool, high_contrast)]
        #[qproperty(bool, compact_rows)]
        #[qproperty(bool, show_footer_credits)]
        #[qproperty(bool, screen_reader_hints)]
        #[qproperty(QString, steam_dir)]
        #[qproperty(QString, config_vdf)]
        #[qproperty(bool, live_write)]
        #[qproperty(i32, max_backups)]
        #[qproperty(QString, rtsp_keywords)]
        #[qproperty(QString, lina_keywords)]
        #[qproperty(QString, skip_appids)]
        #[qproperty(QString, skip_keywords)]
        #[qproperty(QVector_QString, log_rows)]
        #[qproperty(bool, logs_cleared_on_exit)]
        type ProtonController = super::ProtonControllerRust;

        #[qinvokable]
        fn close_logs_on_exit(self: Pin<&mut ProtonController>);

        #[qinvokable]
        fn refresh_logs_now(
            self: Pin<&mut ProtonController>,
            limit: i32,
            kind_filter: QString,
            query: QString,
        );

        #[qinvokable]
        fn refresh_status_and_logs(
            self: Pin<&mut ProtonController>,
            limit: i32,
            kind_filter: QString,
            query: QString,
        );

        #[qinvokable]
        fn dry_run(self: Pin<&mut ProtonController>);

        #[qinvokable]
        fn trigger_service_now(self: Pin<&mut ProtonController>);

        #[qinvokable]
        fn force_remap(self: Pin<&mut ProtonController>, confirmed: bool);

        #[qinvokable]
        fn save_rules_and_config(self: Pin<&mut ProtonController>);

        #[qinvokable]
        fn save_ui_settings(self: Pin<&mut ProtonController>);

        #[qsignal]
        fn alert_message(self: Pin<&mut ProtonController>, title: QString, body: QString);
    }

    impl cxx_qt::Initialize for ProtonController {}
}

#[derive(Default)]
pub struct ProtonControllerRust {
    pub status_text: cxx_qt_lib::QString,
    pub summary_text: cxx_qt_lib::QString,
    pub last_action_output: cxx_qt_lib::QString,
    pub theme_name: cxx_qt_lib::QString,
    pub font_family: cxx_qt_lib::QString,
    pub font_size: i32,
    pub dyslexia_friendly: bool,
    pub high_contrast: bool,
    pub compact_rows: bool,
    pub show_footer_credits: bool,
    pub screen_reader_hints: bool,
    pub steam_dir: cxx_qt_lib::QString,
    pub config_vdf: cxx_qt_lib::QString,
    pub live_write: bool,
    pub max_backups: i32,
    pub rtsp_keywords: cxx_qt_lib::QString,
    pub lina_keywords: cxx_qt_lib::QString,
    pub skip_appids: cxx_qt_lib::QString,
    pub skip_keywords: cxx_qt_lib::QString,
    pub log_rows: cxx_qt_lib::QVector<cxx_qt_lib::QString>,
    pub logs_cleared_on_exit: bool,
}

fn split_csv(s: &str, lower: bool) -> Vec<String> {
    s.split(',')
        .map(|part| part.trim())
        .filter(|part| !part.is_empty())
        .map(|part| {
            if lower {
                part.to_lowercase()
            } else {
                part.to_string()
            }
        })
        .collect()
}

impl cxx_qt::Initialize for proton_bridge::ProtonController {
    fn initialize(mut self: Pin<&mut Self>) {
        let cfg = load_config();
        let (detected_dir, detected_vdf) = detect_steam_paths();

        let resolved_dir = detected_dir.to_string_lossy().into_owned();
        let resolved_vdf = if detected_vdf.exists() {
            detected_vdf.to_string_lossy().into_owned()
        } else {
            PathBuf::from(&resolved_dir)
                .join("config/config.vdf")
                .to_string_lossy()
                .into_owned()
        };

        self.as_mut()
            .set_theme_name(cxx_qt_lib::QString::from(&cfg.ui.theme));
        self.as_mut()
            .set_font_family(cxx_qt_lib::QString::from(&cfg.ui.font_family));
        self.as_mut().set_font_size(i32::from(cfg.ui.font_size));
        self.as_mut()
            .set_dyslexia_friendly(cfg.ui.dyslexia_friendly);
        self.as_mut().set_high_contrast(cfg.ui.high_contrast);
        self.as_mut().set_compact_rows(cfg.ui.compact_rows);
        self.as_mut()
            .set_show_footer_credits(cfg.ui.show_footer_credits);
        self.as_mut()
            .set_screen_reader_hints(cfg.ui.screen_reader_hints);

        self.as_mut()
            .set_steam_dir(cxx_qt_lib::QString::from(resolved_dir.as_str()));
        self.as_mut()
            .set_config_vdf(cxx_qt_lib::QString::from(resolved_vdf.as_str()));
        self.as_mut().set_live_write(cfg.live_write);

        self.as_mut().set_max_backups(cfg.max_backups as i32);
        self.as_mut()
            .set_rtsp_keywords(cxx_qt_lib::QString::from(&cfg.rtsp_keywords.join(", ")));
        self.as_mut()
            .set_lina_keywords(cxx_qt_lib::QString::from(&cfg.lina_keywords.join(", ")));
        self.as_mut()
            .set_skip_appids(cxx_qt_lib::QString::from(&cfg.skip_appids.join(", ")));
        self.as_mut()
            .set_skip_keywords(cxx_qt_lib::QString::from(&cfg.skip_keywords.join(", ")));

        let logs_closed = is_logs_closed_persisted();
        self.as_mut().set_logs_cleared_on_exit(logs_closed);

        self.refresh_status_and_logs(
            250,
            cxx_qt_lib::QString::from("ALL"),
            cxx_qt_lib::QString::from(""),
        );
    }
}

impl proton_bridge::ProtonController {
    fn sync_steam_paths(mut self: Pin<&mut Self>) -> (PathBuf, PathBuf) {
        let current_dir = self.as_ref().steam_dir().to_string();
        let (detected_dir, detected_vdf) = detect_steam_paths();

        let steam_dir = if current_dir.trim().is_empty() {
            detected_dir
        } else {
            PathBuf::from(current_dir.trim())
        };

        let current_vdf = self.as_ref().config_vdf().to_string();
        let config_vdf = if current_vdf.trim().is_empty() {
            if detected_vdf.exists() && steam_dir == detect_steam_paths().0 {
                detected_vdf
            } else {
                steam_dir.join("config/config.vdf")
            }
        } else {
            PathBuf::from(current_vdf.trim())
        };

        self.as_mut()
            .set_steam_dir(cxx_qt_lib::QString::from(steam_dir.to_string_lossy().as_ref()));
        self.as_mut()
            .set_config_vdf(cxx_qt_lib::QString::from(config_vdf.to_string_lossy().as_ref()));

        (steam_dir, config_vdf)
    }

    pub fn close_logs_on_exit(mut self: Pin<&mut Self>) {
        set_logs_closed_persisted(true);
        self.as_mut().set_logs_cleared_on_exit(true);
        let empty = cxx_qt_lib::QVector::<cxx_qt_lib::QString>::default();
        self.as_mut().set_log_rows(empty);
        self.as_mut()
            .set_summary_text(cxx_qt_lib::QString::from("Logs closed."));
    }

    pub fn refresh_logs_now(
        mut self: Pin<&mut Self>,
        limit: i32,
        kind_filter: cxx_qt_lib::QString,
        query: cxx_qt_lib::QString,
    ) {
        set_logs_closed_persisted(false);
        self.as_mut().set_logs_cleared_on_exit(false);
        self.refresh_status_and_logs(limit, kind_filter, query);
    }

    pub fn refresh_status_and_logs(
        mut self: Pin<&mut Self>,
        limit: i32,
        kind_filter: cxx_qt_lib::QString,
        query: cxx_qt_lib::QString,
    ) {
        let _ = self.as_mut().sync_steam_paths();
        let watcher = watcher_status();
        let steam_state = if is_steam_running() {
            "running"
        } else {
            "closed"
        };
        self.as_mut().set_status_text(cxx_qt_lib::QString::from(
            &format!("Path watcher: {watcher}  |  Steam: {steam_state}"),
        ));

        if *self.as_ref().logs_cleared_on_exit() {
            let empty = cxx_qt_lib::QVector::<cxx_qt_lib::QString>::default();
            self.as_mut().set_log_rows(empty);
            self.as_mut()
                .set_summary_text(cxx_qt_lib::QString::from("Logs closed."));
            return;
        }

        let high_contrast = *self.as_ref().high_contrast();
        let filter_str = kind_filter.to_string();
        let query_lower = query.to_string().trim().to_lowercase();

        let excluded_appids = split_csv(&self.as_ref().skip_appids().to_string(), false);
        let excluded_keywords = split_csv(&self.as_ref().skip_keywords().to_string(), true);
        let filter_rules = LogFilterRules {
            excluded_appids: &excluded_appids,
            excluded_keywords: &excluded_keywords,
        };

        let rows = parse_journal_logs(limit.max(1) as usize, &filter_rules);

        let mut set_count = 0usize;
        let mut keep_count = 0usize;
        let mut skip_count = 0usize;
        let mut err_count = 0usize;
        let mut formatted = cxx_qt_lib::QVector::<cxx_qt_lib::QString>::default();

        for row in rows {
            match row.kind {
                crate::system::LogKind::Set => set_count += 1,
                crate::system::LogKind::Keep => keep_count += 1,
                crate::system::LogKind::Skip => skip_count += 1,
                crate::system::LogKind::Err => err_count += 1,
                crate::system::LogKind::Info => {}
            }
            let kind_label = row.kind.as_str();
            if filter_str != "ALL" && kind_label != filter_str {
                continue;
            }
            if !query_lower.is_empty()
                && !row.message.to_lowercase().contains(&query_lower)
                && !row.timestamp.to_lowercase().contains(&query_lower)
            {
                continue;
            }
            let (bg, fg) = row.kind.colors(high_contrast);
            let packed = format!(
                "{}|{}|{}|{}|{}",
                kind_label, bg, fg, row.timestamp, row.message
            );
            formatted.append(cxx_qt_lib::QString::from(&packed));
        }

        let visible_len = formatted.len();
        self.as_mut().set_log_rows(formatted);
        self.as_mut().set_summary_text(cxx_qt_lib::QString::from(
            &format!(
                "Showing {visible_len} rows  |  SET: {set_count}  |  KEEP: {keep_count}  |  SKIP: {skip_count}  |  ERR: {err_count}"
            ),
        ));
    }

    pub fn dry_run(mut self: Pin<&mut Self>) {
        match run_script_flag("--dry-run") {
            Ok(text) => {
                let sanitized: String = text
                    .lines()
                    .map(|line| {
                        line.chars()
                            .filter(|c| !c.is_control())
                            .collect::<String>()
                    })
                    .collect::<Vec<_>>()
                    .join("\n");

                self.as_mut()
                    .set_last_action_output(cxx_qt_lib::QString::from(&sanitized));
            }
            Err(err) => {
                self.as_mut().alert_message(
                    cxx_qt_lib::QString::from("Dry-Run Error"),
                    cxx_qt_lib::QString::from(&err),
                );
            }
        }
    }

    pub fn trigger_service_now(mut self: Pin<&mut Self>) {
        if let Err(err) = trigger_service() {
            self.as_mut().alert_message(
                cxx_qt_lib::QString::from("Service Trigger"),
                cxx_qt_lib::QString::from(&err),
            );
        }
        set_logs_closed_persisted(false);
        self.as_mut().set_logs_cleared_on_exit(false);
        self.refresh_status_and_logs(
            250,
            cxx_qt_lib::QString::from("ALL"),
            cxx_qt_lib::QString::from(""),
        );
    }

    pub fn force_remap(mut self: Pin<&mut Self>, confirmed: bool) {
        let live_write = *self.as_ref().live_write();
        if is_steam_running() && !live_write {
            self.as_mut().alert_message(
                cxx_qt_lib::QString::from("Steam Is Running"),
                cxx_qt_lib::QString::from(
                    "Close Steam before running Force Re-Map, or enable live writes in Config.",
                ),
            );
            return;
        }
        if !confirmed {
            return;
        }
        let (steam_dir, config_vdf) = self.as_mut().sync_steam_paths();
        let cfg = load_config();
        let state_dir = default_state_dir();
        let rules = rules_from_config(&cfg);

        if !is_steam_running() {
            let _ = drain_pending_if_steam_closed(&steam_dir, &state_dir, cfg.max_backups as usize);
        }

        match run_engine(
            &steam_dir,
            Some(&config_vdf),
            &state_dir,
            cfg.max_backups as usize,
            &rules,
            false,
            live_write,
            true,
        ) {
            Ok(outcome) => {
                let msg = format!("{outcome:?}");
                self.as_mut()
                    .set_last_action_output(cxx_qt_lib::QString::from(&msg));
                self.as_mut().alert_message(
                    cxx_qt_lib::QString::from("Force Re-Map Complete"),
                    cxx_qt_lib::QString::from(&msg),
                );
            }
            Err(err) => {
                self.as_mut().alert_message(
                    cxx_qt_lib::QString::from("Force Re-Map Error"),
                    cxx_qt_lib::QString::from(&err),
                );
            }
        }
        set_logs_closed_persisted(false);
        self.as_mut().set_logs_cleared_on_exit(false);
        self.refresh_status_and_logs(
            250,
            cxx_qt_lib::QString::from("ALL"),
            cxx_qt_lib::QString::from(""),
        );
    }

    pub fn save_rules_and_config(mut self: Pin<&mut Self>) {
        let _ = self.as_mut().sync_steam_paths();
        let mut cfg = load_config();
        cfg.live_write = *self.as_ref().live_write();
        cfg.max_backups = (*self.as_ref().max_backups()).clamp(1, 50) as u32;
        cfg.rtsp_keywords = split_csv(&self.as_ref().rtsp_keywords().to_string(), true);
        cfg.lina_keywords = split_csv(&self.as_ref().lina_keywords().to_string(), true);
        cfg.skip_appids = split_csv(&self.as_ref().skip_appids().to_string(), false);
        cfg.skip_keywords = split_csv(&self.as_ref().skip_keywords().to_string(), true);
        if let Err(err) = save_config(&cfg) {
            self.as_mut().alert_message(
                cxx_qt_lib::QString::from("Save Error"),
                cxx_qt_lib::QString::from(&err),
            );
        } else {
            self.as_mut().alert_message(
                cxx_qt_lib::QString::from("Saved"),
                cxx_qt_lib::QString::from("Rules and configuration saved."),
            );
        }
    }

    pub fn save_ui_settings(mut self: Pin<&mut Self>) {
        let mut cfg = load_config();
        cfg.ui.theme = self.as_ref().theme_name().to_string();
        cfg.ui.font_family = self.as_ref().font_family().to_string();
        cfg.ui.font_size = (*self.as_ref().font_size()).clamp(8, 18) as u16;
        cfg.ui.dyslexia_friendly = *self.as_ref().dyslexia_friendly();
        cfg.ui.high_contrast = *self.as_ref().high_contrast();
        cfg.ui.compact_rows = *self.as_ref().compact_rows();
        cfg.ui.show_footer_credits = *self.as_ref().show_footer_credits();
        cfg.ui.screen_reader_hints = *self.as_ref().screen_reader_hints();
        if let Err(err) = save_config(&cfg) {
            self.as_mut().alert_message(
                cxx_qt_lib::QString::from("Settings Error"),
                cxx_qt_lib::QString::from(&err),
            );
        }
        self.refresh_status_and_logs(
            250,
            cxx_qt_lib::QString::from("ALL"),
            cxx_qt_lib::QString::from(""),
        );
    }
}