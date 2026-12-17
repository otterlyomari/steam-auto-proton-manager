use directories::ProjectDirs;
use serde::{Deserialize, Serialize};
use std::fs;
use std::path::PathBuf;

#[derive(Debug, Clone, Serialize, Deserialize)]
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

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AppConfig {
    pub max_backups: u32,
    pub rtsp_keywords: Vec<String>,
    pub lina_keywords: Vec<String>,
    pub skip_appids: Vec<String>,
    pub skip_keywords: Vec<String>,
    pub ui: UiSettings,
}

impl Default for AppConfig {
    fn default() -> Self {
        Self {
            max_backups: 5,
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

pub fn save_config(cfg: &AppConfig) -> Result<(), String> {
    let path = config_path();
    if let Some(parent) = path.parent() {
        fs::create_dir_all(parent).map_err(|e| e.to_string())?;
    }
    let json = serde_json::to_string_pretty(cfg).map_err(|e| e.to_string())?;
    fs::write(path, json).map_err(|e| e.to_string())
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