use directories::ProjectDirs;
use serde::{Deserialize, Serialize};
use std::fs;
use std::path::PathBuf;

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(default)]
pub struct UiSettings {
    pub theme: String,
    pub font_family: String,
    pub font_size: u16,
    pub compact_rows: bool,
    pub show_footer_credits: bool,
    pub dyslexia_friendly: bool,
    pub high_contrast: bool,
    pub screen_reader_hints: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(default)]
pub struct AppConfig {
    pub live_write: bool,
    pub max_backups: u32,
    pub rtsp_keywords: Vec<String>,
    pub lina_keywords: Vec<String>,
    pub skip_appids: Vec<String>,
    pub skip_keywords: Vec<String>,
    pub ui: UiSettings,
}

impl Default for UiSettings {
    fn default() -> Self {
        Self {
            theme: "Emerald Frost".to_string(),
            font_family: "Sans Serif".to_string(),
            font_size: 11,
            compact_rows: false,
            show_footer_credits: true,
            dyslexia_friendly: false,
            high_contrast: false,
            screen_reader_hints: true,
        }
    }
}

impl Default for AppConfig {
    fn default() -> Self {
        Self {
            max_backups: 5,
            live_write: false,
            rtsp_keywords: vec![
                "visual novel".to_string(),
                "utawarerumono".to_string(),
                "trails".to_string(),
                "atelier".to_string(),
                "neptunia".to_string(),
                "danganronpa".to_string(),
                "ys ".to_string(),
                "kingdom hearts".to_string(),
            ],
            lina_keywords: vec!["lina".to_string()],
            skip_appids: vec!["3245490".to_string()],
            skip_keywords: vec![
                "saveeditor".to_string(),
                "save editor".to_string(),
                "slimevr".to_string(),
                "wallpaper engine".to_string(),
                "lossless scaling".to_string(),
            ],
            ui: UiSettings::default(),
        }
    }
}

pub fn config_path() -> PathBuf {
    if let Some(dirs) = ProjectDirs::from("", "", "steam-auto-proton") {
        return dirs.config_dir().join("config.json");
    }
    PathBuf::from("~/.config/steam-auto-proton/config.json")
}

pub fn rules_from_config(cfg: &AppConfig) -> crate::mapper::RulesConfig {
    let mut rules = crate::mapper::RulesConfig::default();
    if !cfg.rtsp_keywords.is_empty() {
        rules.rtsp_keywords = cfg.rtsp_keywords.clone();
    }
    if !cfg.lina_keywords.is_empty() {
        rules.lina_keywords = cfg.lina_keywords.clone();
    }
    rules.skip_appids = cfg.skip_appids.iter().cloned().collect();
    if !cfg.skip_keywords.is_empty() {
        rules.skip_keywords = cfg.skip_keywords.clone();
    }
    rules
}

pub fn save_config(cfg: &AppConfig) -> Result<(), String> {
    let path = config_path();
    eprintln!("[config] saving to {}", path.display());
    if let Some(parent) = path.parent() {
        fs::create_dir_all(parent).map_err(|e| {
            eprintln!("[config] create_dir_all failed for {}: {e}", parent.display());
            e.to_string()
        })?;
    }
    let json = serde_json::to_string_pretty(cfg).map_err(|e| e.to_string())?;
    fs::write(&path, json).map_err(|e| {
        eprintln!("[config] write failed for {}: {e}", path.display());
        e.to_string()
    })
}

pub fn load_config() -> AppConfig {
    let path = config_path();
    if !path.exists() {
        let def = AppConfig::default();
        let _ = save_config(&def);
        return def;
    }
    fs::read_to_string(&path)
        .ok()
        .and_then(|raw| serde_json::from_str::<AppConfig>(&raw).ok())
        .unwrap_or_default()
}