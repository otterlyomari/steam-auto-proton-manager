use std::fs;
use std::io::Write;
use std::path::{Path, PathBuf};
use std::time::{Duration, SystemTime};

use crate::vdf::parse_vdf;

#[derive(Debug, Clone)]
pub struct BackupReport {
    pub healed_from: Option<PathBuf>,
    pub snapshot_written: Option<PathBuf>,
    pub base_initialized: bool,
}

pub fn atomic_write(target: &Path, content: &str) -> Result<(), String> {
    let parent = target.parent().ok_or("Target path has no parent")?;
    fs::create_dir_all(parent).map_err(|e| format!("Failed creating dir: {e}"))?;

    let tmp_path = parent.join(format!(
        ".{}.tmp.{}",
        target
            .file_name()
            .and_then(|n| n.to_str())
            .unwrap_or("config.vdf"),
        std::process::id()
    ));

    {
        let mut f = fs::File::create(&tmp_path)
            .map_err(|e| format!("Failed creating temp file: {e}"))?;
        f.write_all(content.as_bytes())
            .map_err(|e| format!("Failed writing temp file: {e}"))?;
        f.sync_all()
            .map_err(|e| format!("Failed syncing temp file: {e}"))?;
    }

    fs::rename(&tmp_path, target).map_err(|e| format!("Failed atomic rename: {e}"))?;
    Ok(())
}

pub fn is_valid_config_vdf(path: &Path) -> bool {
    let Ok(data) = fs::read_to_string(path) else {
        return false;
    };
    if data.trim().is_empty() {
        return false;
    }
    match parse_vdf(&data) {
        Ok(doc) => doc.validate_steam_config().is_ok(),
        Err(_) => false,
    }
}

fn backup_dir_for(state_dir: &Path) -> PathBuf {
    state_dir.join("backups")
}

fn candidate_backups(backup_dir: &Path, max_backups: usize) -> Vec<PathBuf> {
    let mut list = Vec::new();
    for i in 1..=max_backups.max(1) {
        list.push(backup_dir.join(format!("config.vdf.bak.{i}")));
    }
    list.push(backup_dir.join("config.vdf.base.vdf"));
    list
}

pub fn guard_and_backup(
    config_vdf: &Path,
    state_dir: &Path,
    max_backups: usize,
    min_backup_interval: Duration,
    force_snapshot: bool,
) -> Result<BackupReport, String> {
    let backup_dir = backup_dir_for(state_dir);
    fs::create_dir_all(&backup_dir).map_err(|e| format!("Backup dir error: {e}"))?;

    let mut report = BackupReport {
        healed_from: None,
        snapshot_written: None,
        base_initialized: false,
    };

    if !is_valid_config_vdf(config_vdf) {
        let candidates = candidate_backups(&backup_dir, max_backups);
        let good = candidates.into_iter().find(|p| p.exists() && is_valid_config_vdf(p));
        let Some(src) = good else {
            return Err("config.vdf is invalid/missing and no valid backup exists".into());
        };
        let raw = fs::read_to_string(&src).map_err(|e| format!("Read backup failed: {e}"))?;
        atomic_write(config_vdf, &raw)?;
        report.healed_from = Some(src);
    }

    let base_path = backup_dir.join("config.vdf.base.vdf");
    if !base_path.exists() && is_valid_config_vdf(config_vdf) {
        let raw = fs::read_to_string(config_vdf).map_err(|e| format!("Read config failed: {e}"))?;
        atomic_write(&base_path, &raw)?;
        report.base_initialized = true;
    }

    let bak1 = backup_dir.join("config.vdf.bak.1");
    let should_snapshot = force_snapshot
        || !bak1.exists()
        || fs::metadata(&bak1)
            .and_then(|m| m.modified())
            .ok()
            .and_then(|t| SystemTime::now().duration_since(t).ok())
            .map(|age| age >= min_backup_interval)
            .unwrap_or(true);

    if should_snapshot && is_valid_config_vdf(config_vdf) {
        let cap = max_backups.max(1);
        for i in (1..cap).rev() {
            let older = backup_dir.join(format!("config.vdf.bak.{}", i + 1));
            let newer = backup_dir.join(format!("config.vdf.bak.{i}"));
            if newer.exists() {
                let _ = fs::rename(&newer, &older);
            }
        }
        let raw = fs::read_to_string(config_vdf).map_err(|e| format!("Read config failed: {e}"))?;
        atomic_write(&bak1, &raw)?;
        report.snapshot_written = Some(bak1);
    }

    Ok(report)
}