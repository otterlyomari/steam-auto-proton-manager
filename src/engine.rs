use std::fs;
use std::path::{Path, PathBuf};
use std::time::Duration;

use crate::backup::{atomic_write, guard_and_backup, is_valid_config_vdf};
use crate::mapper::{discover_apps, plan_mappings, stage_pending, PlannedAction, RulesConfig};
use crate::vdf::{parse_vdf, serialize_vdf};

#[derive(Debug, Clone)]
pub enum RunOutcome {
    DryRun {
        would_set: usize,
        keep: usize,
        skip: usize,
    },
    Staged {
        staged: usize,
        keep: usize,
        skip: usize,
    },
    Applied {
        set: usize,
        drained: usize,
        keep: usize,
        skip: usize,
    },
}

pub fn detect_steam_paths() -> (PathBuf, PathBuf) {
    let mut candidates: Vec<PathBuf> = Vec::new();

    if let Ok(env_dir) = std::env::var("STEAM_DIR") {
        let trimmed = env_dir.trim();
        if !trimmed.is_empty() {
            candidates.push(PathBuf::from(trimmed));
        }
    }

    if let Ok(home) = std::env::var("HOME") {
        let home_path = PathBuf::from(&home);
        let data_home = std::env::var("XDG_DATA_HOME")
            .ok()
            .filter(|v| !v.trim().is_empty())
            .map(PathBuf::from)
            .unwrap_or_else(|| home_path.join(".local/share"));

        candidates.push(data_home.join("Steam"));
        candidates.push(home_path.join(".local/share/Steam"));
        candidates.push(home_path.join(".steam/steam"));
        candidates.push(home_path.join(".steam/root"));
        candidates.push(home_path.join(".var/app/com.valvesoftware.Steam/.local/share/Steam"));
        candidates.push(home_path.join(".var/app/com.valvesoftware.Steam/.steam/steam"));
    }

    let picked = candidates
        .into_iter()
        .find(|p| is_steam_install(p))
        .unwrap_or_else(|| {
            std::env::var("HOME")
                .map(|h| PathBuf::from(h).join(".local/share/Steam"))
                .unwrap_or_else(|_| PathBuf::from("/usr/local/share/Steam"))
        });

    let config_vdf = picked.join("config/config.vdf");
    (picked, config_vdf)
}

fn is_steam_install(dir: &Path) -> bool {
    dir.join("config/config.vdf").is_file()
        || dir.join("steamapps/libraryfolders.vdf").is_file()
        || dir.join("steam.sh").is_file()
}

pub fn default_steam_dir() -> PathBuf {
    detect_steam_paths().0
}

pub fn default_state_dir() -> PathBuf {
    if let Ok(state_home) = std::env::var("XDG_STATE_HOME") {
        let trimmed = state_home.trim();
        if !trimmed.is_empty() {
            return PathBuf::from(trimmed).join("steam-auto-proton");
        }
    }
    std::env::var("HOME")
        .map(|h| PathBuf::from(h).join(".local/state/steam-auto-proton"))
        .unwrap_or_else(|_| PathBuf::from("/tmp/steam-auto-proton"))
}

pub fn is_steam_running() -> bool {
    crate::system::is_steam_running()
}

fn log_planned_actions(phase: &str, actions: &[PlannedAction]) {
    for action in actions {
        match action {
            PlannedAction::Set {
                app_id,
                name,
                entry,
                reason,
            } => {
                eprintln!(
                    "[SET] phase={phase} app_id={app_id} name={name:?} tool={:?} reason={reason}",
                    entry.name
                );
            }
            PlannedAction::Keep { app_id, name } => {
                eprintln!("[KEEP] phase={phase} app_id={app_id} name={name:?}");
            }
            PlannedAction::Skip {
                app_id,
                name,
                reason,
            } => {
                eprintln!("[SKIP] phase={phase} app_id={app_id} name={name:?} reason={reason}");
            }
        }
    }
}

pub fn drain_pending_if_steam_closed(
    steam_dir: &Path,
    state_dir: &Path,
    max_backups: usize,
) -> Result<Option<usize>, String> {
    let pending_path = state_dir.join("pending_compat.tsv");
    if !pending_path.exists() || is_steam_running() {
        return Ok(None);
    }

    let config_vdf = steam_dir.join("config/config.vdf");
    let _ = guard_and_backup(&config_vdf, state_dir, max_backups, Duration::ZERO, true)?;
    let raw = fs::read_to_string(&config_vdf).map_err(|e| format!("Read config.vdf failed: {e}"))?;
    let mut doc = parse_vdf(&raw)?;
    let drained = crate::mapper::drain_pending(&pending_path, &mut doc)?;
    if drained > 0 {
        let serialized = serialize_vdf(&doc);
        atomic_write(&config_vdf, &serialized)?;
        if !is_valid_config_vdf(&config_vdf) {
            let _ = guard_and_backup(&config_vdf, state_dir, max_backups, Duration::ZERO, false)?;
            return Err("Drained config.vdf failed validation; restored from backup".into());
        }
    }
    let _ = fs::remove_file(&pending_path);
    Ok(Some(drained))
}

pub fn run_engine(
    steam_dir: &Path,
    config_vdf_override: Option<&Path>,
    state_dir: &Path,
    max_backups: usize,
    rules: &RulesConfig,
    dry_run: bool,
    live_write: bool,
    force: bool,
) -> Result<RunOutcome, String> {
    let config_vdf = config_vdf_override
        .filter(|p| !p.as_os_str().is_empty())
        .map(Path::to_path_buf)
        .unwrap_or_else(|| steam_dir.join("config/config.vdf"));

    let backup_report = guard_and_backup(&config_vdf, state_dir, max_backups, Duration::ZERO, false)?;
    let raw = fs::read_to_string(&config_vdf).map_err(|e| format!("Read config.vdf failed: {e}"))?;
    let mut doc = parse_vdf(&raw)?;
    let apps = discover_apps(steam_dir);
    let actions = plan_mappings(&doc, &apps, rules, force);

    let mut set_n = 0usize;
    let mut keep_n = 0usize;
    let mut skip_n = 0usize;
    for a in &actions {
        match a {
            PlannedAction::Set { .. } => set_n += 1,
            PlannedAction::Keep { .. } => keep_n += 1,
            PlannedAction::Skip { .. } => skip_n += 1,
        }
    }

    if dry_run {
        let _ = backup_report;
        log_planned_actions("dry-run", &actions);
        return Ok(RunOutcome::DryRun {
            would_set: set_n,
            keep: keep_n,
            skip: skip_n,
        });
    }

    if is_steam_running() && !live_write {
        log_planned_actions("stage", &actions);
        let pending_path = state_dir.join("pending_compat.tsv");
        let staged = stage_pending(&pending_path, &actions)?;
        return Ok(RunOutcome::Staged {
            staged,
            keep: keep_n,
            skip: skip_n,
        });
    }

    log_planned_actions("apply", &actions);
    for a in &actions {
        if let PlannedAction::Set { app_id, entry, .. } = a {
            doc.set_compat_entry(&app_id, entry.clone());
        }
    }

    let _ = guard_and_backup(&config_vdf, state_dir, max_backups, Duration::ZERO, true)?;
    let serialized = serialize_vdf(&doc);
    atomic_write(&config_vdf, &serialized)?;

    if !is_valid_config_vdf(&config_vdf) {
        let _ = guard_and_backup(&config_vdf, state_dir, max_backups, Duration::ZERO, false)?;
        return Err("Post-write validation failed; restored from backup".into());
    }

    Ok(RunOutcome::Applied {
        set: set_n,
        drained: 0,
        keep: keep_n,
        skip: skip_n,
    })
}