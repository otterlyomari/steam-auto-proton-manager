use std::collections::{BTreeMap, HashSet};
use std::fs;
use std::path::{Path, PathBuf};

use crate::backup::atomic_write;
use crate::vdf::{CompatEntry, VdfDoc, VdfValue, parse_vdf};

#[derive(Debug, Clone)]
pub struct RulesConfig {
    pub rtsp_keywords: Vec<String>,
    pub lina_keywords: Vec<String>,
    pub skip_appids: HashSet<String>,
    pub skip_keywords: Vec<String>,
    pub target_tool: String,
    pub rtsp_tool: String,
    pub lina_tool: String,
    pub priority: String,
}

impl Default for RulesConfig {
    fn default() -> Self {
        Self {
            rtsp_keywords: vec!["rtsp".into()],
            lina_keywords: vec!["lina".into()],
            skip_appids: HashSet::new(),
            skip_keywords: vec![
                "proton".into(),
                "steam linux runtime".into(),
                "redistributable".into(),
            ],
            target_tool: "proton_experimental".into(),
            rtsp_tool: "Proton-GE RTSP Latest".into(),
            lina_tool: "GE-Proton10-34-lina-fixes-v2".into(),
            priority: "250".into(),
        }
    }
}

#[derive(Debug, Clone)]
pub struct AppInfo {
    pub app_id: String,
    pub name: String,
}

#[allow(dead_code)]
#[derive(Debug, Clone)]
pub enum PlannedAction {
    Set { app_id: String, name: String, entry: CompatEntry, reason: String },
    Keep { app_id: String, name: String },
    Skip { app_id: String, name: String, reason: String },
}

pub fn discover_apps(steam_dir: &Path) -> Vec<AppInfo> {
    let mut apps = BTreeMap::<String, String>::new();
    let mut roots = vec![steam_dir.join("steamapps")];

    let lib_vdf = steam_dir.join("steamapps/libraryfolders.vdf");
    if let Ok(raw) = fs::read_to_string(&lib_vdf) {
        if let Ok(doc) = parse_vdf(&raw) {
            collect_library_paths(&doc.roots, &mut roots);
        }
    }

    for root in roots {
        let Ok(entries) = fs::read_dir(&root) else { continue };
        for entry in entries.flatten() {
            let path = entry.path();
            let Some(fname) = path.file_name().and_then(|n| n.to_str()) else { continue };
            if fname.starts_with("appmanifest_") && fname.ends_with(".acf") {
                if let Ok(raw) = fs::read_to_string(&path) {
                    if let Some((id, name)) = parse_manifest(&raw) {
                        apps.entry(id).or_insert(name);
                    }
                }
            }
        }
    }

    apps.into_iter()
        .map(|(app_id, name)| AppInfo { app_id, name })
        .collect()
}

fn collect_library_paths(entries: &[(String, VdfValue)], out: &mut Vec<PathBuf>) {
    for (k, v) in entries {
        if k.eq_ignore_ascii_case("path") {
            if let VdfValue::Str(p) = v {
                out.push(PathBuf::from(p).join("steamapps"));
            }
        } else if let VdfValue::Obj(inner) = v {
            collect_library_paths(inner, out);
        }
    }
}

fn parse_manifest(raw: &str) -> Option<(String, String)> {
    let mut app_id = None;
    let mut name = None;

    for line in raw.lines() {
        let Some((key, val)) = parse_acf_kv(line) else { continue };
        if key.eq_ignore_ascii_case("appid") {
            let cleaned = sanitize_acf_str(val);
            if !cleaned.is_empty() {
                app_id = Some(cleaned);
            }
        } else if key.eq_ignore_ascii_case("name") {
            let cleaned = sanitize_acf_str(val);
            if !cleaned.is_empty() {
                name = Some(cleaned);
            }
        }
    }

    Some((app_id?, name.unwrap_or_else(|| "Unknown".into())))
}

fn parse_acf_kv(line: &str) -> Option<(&str, &str)> {
    let mut quotes = Vec::new();
    let mut escaped = false;

    for (idx, ch) in line.char_indices() {
        if escaped {
            escaped = false;
            continue;
        }
        match ch {
            '\\' => escaped = true,
            '"' => quotes.push(idx),
            _ => {}
        }
    }

    if quotes.len() < 4 {
        return None;
    }

    let key = &line[quotes[0] + 1..quotes[1]];
    let val = &line[quotes[2] + 1..quotes[3]];
    Some((key, val))
}

fn sanitize_acf_str(s: &str) -> String {
    s.replace("\\\"", "\"")
        .replace("\\\\", "\\")
        .chars()
        .filter(|c| !c.is_control())
        .collect::<String>()
        .trim()
        .to_string()
}

fn is_non_game_app(app: &AppInfo, rules: &RulesConfig) -> Option<String> {
    let app_id = app.app_id.trim();
    if !app_id.is_empty() && rules.skip_appids.iter().any(|id| id.trim() == app_id) {
        return Some("excluded by app_id".into());
    }

    let lower = app.name.to_lowercase();
    if let Some(kw) = rules
        .skip_keywords
        .iter()
        .map(|k| k.trim())
        .find(|k| !k.is_empty() && lower.contains(&k.to_lowercase()))
    {
        return Some(format!("excluded by rule '{kw}'"));
    }

    const BUILTIN_SKIP: &[&str] = &[
        "proton ",
        "steam linux runtime",
        "steamworks common redistributables",
        "soundtrack",
        "dedicated server",
        "sdk",
    ];
    if let Some(tag) = BUILTIN_SKIP.iter().find(|t| lower.contains(*t)) {
        return Some(format!("software / not a game ({})", tag.trim()));
    }

    None
}

pub fn plan_mappings(
    doc: &VdfDoc,
    apps: &[AppInfo],
    rules: &RulesConfig,
    force: bool,
) -> Vec<PlannedAction> {
    let mut actions = Vec::with_capacity(apps.len());

    for app in apps {
        if let Some(reason) = is_non_game_app(app, rules) {
            actions.push(PlannedAction::Skip {
                app_id: app.app_id.clone(),
                name: app.name.clone(),
                reason,
            });
            continue;
        }

        if doc.get_compat_entry(&app.app_id).is_some() {
            // Keep existing mappings (manual or prior tool runs).
            // If you ever want --force to overwrite different tools, gate that here.
            actions.push(PlannedAction::Keep {
                app_id: app.app_id.clone(),
                name: app.name.clone(),
            });
            continue;
        }

        let lower_name = app.name.to_lowercase();
        let (reason, tool) = if rules
            .rtsp_keywords
            .iter()
            .any(|k| !k.is_empty() && lower_name.contains(&k.to_lowercase()))
        {
            (
                "unmapped game (rtsp match)".to_string(),
                rules.rtsp_tool.as_str(),
            )
        } else if rules
            .lina_keywords
            .iter()
            .any(|k| !k.is_empty() && lower_name.contains(&k.to_lowercase()))
        {
            (
                "unmapped game (lina match)".to_string(),
                rules.lina_tool.as_str(),
            )
        } else if force {
            ("forced unmapped game".to_string(), rules.target_tool.as_str())
        } else {
            ("unmapped game".to_string(), rules.target_tool.as_str())
        };

        actions.push(PlannedAction::Set {
            app_id: app.app_id.clone(),
            name: app.name.clone(),
            entry: CompatEntry {
                name: tool.to_string(),
                config: String::new(),
                priority: rules.priority.clone(),
            },
            reason,
        });
    }

    actions
}

pub fn stage_pending(pending_path: &Path, actions: &[PlannedAction]) -> Result<usize, String> {
    if let Some(parent) = pending_path.parent() {
        fs::create_dir_all(parent).map_err(|e| format!("Pending dir error: {e}"))?;
    }
    let mut lines = Vec::new();
    for a in actions {
        if let PlannedAction::Set { app_id, entry, .. } = a {
            lines.push(format!("{app_id}\t{}\t{}\t{}", entry.name, entry.config, entry.priority));
        }
    }
    let count = lines.len();
    atomic_write(pending_path, &lines.join("\n"))?;
    Ok(count)
}

pub fn drain_pending(pending_path: &Path, doc: &mut VdfDoc) -> Result<usize, String> {
    if !pending_path.exists() {
        return Ok(0);
    }
    let raw = fs::read_to_string(pending_path).map_err(|e| format!("Pending read error: {e}"))?;
    let mut applied = 0;
    for line in raw.lines().filter(|l| !l.trim().is_empty()) {
        let cols: Vec<&str> = line.split('\t').collect();
        if cols.len() >= 4 {
            doc.set_compat_entry(
                cols[0],
                CompatEntry {
                    name: cols[1].to_string(),
                    config: cols[2].to_string(),
                    priority: cols[3].to_string(),
                },
            );
            applied += 1;
        }
    }
    let _ = fs::remove_file(pending_path);
    Ok(applied)
}