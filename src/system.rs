use regex::Regex;
use std::path::PathBuf;
use std::process::Command;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum LogKind {
    Set,
    Keep,
    Skip,
    Err,
    Info,
}

impl LogKind {
    pub fn as_str(&self) -> &'static str {
        match self {
            LogKind::Set => "SET",
            LogKind::Keep => "KEEP",
            LogKind::Skip => "SKIP",
            LogKind::Err => "ERR",
            LogKind::Info => "INFO",
        }
    }

    pub fn colors(&self, high_contrast: bool) -> (&'static str, &'static str) {
        if high_contrast {
            match self {
                LogKind::Set => ("#052e16", "#86efac"),
                LogKind::Keep => ("#082f49", "#7dd3fc"),
                LogKind::Skip => ("#422006", "#fde047"),
                LogKind::Err => ("#450a0a", "#fca5a5"),
                LogKind::Info => ("#111827", "#f9fafb"),
            }
        } else {
            match self {
                LogKind::Set => ("#143022", "#4ade80"),
                LogKind::Keep => ("#13263d", "#60a5fa"),
                LogKind::Skip => ("#332711", "#fbbf24"),
                LogKind::Err => ("#361519", "#f87171"),
                LogKind::Info => ("transparent", "#9ab0a5"),
            }
        }
    }
}

#[derive(Debug, Clone)]
pub struct LogEntry {
    pub timestamp: String,
    pub kind: LogKind,
    pub message: String,
}

pub fn resolve_engine_binary() -> PathBuf {
    if let Ok(exe) = std::env::current_exe() {
        if exe.exists() {
            return exe;
        }
    }
    if let Some(home) = std::env::var_os("HOME") {
        let local_bin = PathBuf::from(home).join(".local/bin/steam-auto-proton-qt");
        if local_bin.exists() {
            return local_bin;
        }
    }
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("target/debug/steam-auto-proton-qt")
}

pub fn is_steam_running() -> bool {
    Command::new("pgrep")
        .args(["-x", "steam"])
        .output()
        .map(|o| o.status.success())
        .unwrap_or(false)
}

pub fn watcher_status() -> String {
    Command::new("systemctl")
        .args(["--user", "is-active", "steam-auto-proton.path"])
        .output()
        .ok()
        .map(|o| String::from_utf8_lossy(&o.stdout).trim().to_string())
        .filter(|s| !s.is_empty())
        .unwrap_or_else(|| "unknown".to_string())
}

pub fn trigger_service() -> Result<(), String> {
    let out = Command::new("systemctl")
        .args(["--user", "start", "steam-auto-proton.service"])
        .output()
        .map_err(|e| e.to_string())?;
    if out.status.success() {
        Ok(())
    } else {
        Err(String::from_utf8_lossy(&out.stderr).trim().to_string())
    }
}

pub fn run_script_flag(flag: &str) -> Result<String, String> {
    let bin = resolve_engine_binary();
    if !bin.exists() {
        return Err(format!("Engine binary not found: {}", bin.display()));
    }
    let out = Command::new(&bin)
        .arg(flag)
        .output()
        .map_err(|e| e.to_string())?;

    let mut combined = String::from_utf8_lossy(&out.stdout).to_string();
    let stderr = String::from_utf8_lossy(&out.stderr);
    if !stderr.trim().is_empty() {
        if !combined.is_empty() {
            combined.push('\n');
        }
        combined.push_str(stderr.trim());
    }

    if !out.status.success() && combined.trim().is_empty() {
        return Err(format!("Command exited with status {}", out.status));
    }

   let trimmed = combined.trim();
        if trimmed.is_empty() {
            Ok("Completed with no output.".to_string())
        } else {
            const MAX_CHARS: usize = 16000;
            let chars: Vec<char> = trimmed.chars().collect();
            if chars.len() <= MAX_CHARS {
                return Ok(trimmed.to_string());
            }
            let mut start = chars.len() - MAX_CHARS;
            while start < chars.len() && chars[start] != '\n' {
                start += 1;
            }
            if start < chars.len() {
                start += 1;
            }
            Ok(chars[start..].iter().collect())
    }
}

pub struct LogFilterRules<'a> {
    pub excluded_appids: &'a [String],
    pub excluded_keywords: &'a [String],
}

pub fn should_keep_log_line(line: &str, rules: &LogFilterRules<'_>) -> bool {
    let trimmed = line.trim();
    if trimmed.is_empty() {
        return false;
    }

    // 1. Shell prompts, box corners, and pure dot/spinner lines
    let starts_with_noise = trimmed.starts_with("╰─")
        || trimmed.starts_with("╭─")
        || trimmed.starts_with("└─")
        || trimmed.starts_with("┌─")
        || trimmed.starts_with("❯")
        || trimmed.starts_with("›")
        || trimmed.starts_with("$ ")
        || trimmed.starts_with("# ")
        || trimmed.starts_with("───")
        || trimmed.starts_with("┌")
        || trimmed.starts_with("└")
        || trimmed.starts_with(".-")
        || trimmed.starts_with(":+")
        || trimmed.starts_with(":*")
        || trimmed.starts_with("-*")
        || trimmed.starts_with("=*")
        || trimmed.starts_with(".+");

    if starts_with_noise {
        return false;
    }

    // Pure dot/bullet lines (like "● ● ● ● ● ● ● ●")
    let non_space_chars: Vec<char> = trimmed.chars().filter(|c| !c.is_whitespace()).collect();
    if !non_space_chars.is_empty()
        && non_space_chars
            .iter()
            .all(|c| matches!(c, '●' | '○' | '•' | '·' | '∙'))
    {
        return false;
    }

    // 2. Art/ASCII blocks on the left side (before a " : " or " | " fetch split)
    let left_segment = trimmed
        .split(" : ")
        .next()
        .unwrap_or(trimmed)
        .split("  ")
        .next()
        .unwrap_or(trimmed)
        .trim();
    let left_non_ws = left_segment.chars().filter(|c| !c.is_whitespace()).count();
    if left_non_ws >= 4 {
        let left_art = left_segment
            .chars()
            .filter(|c| {
                matches!(
                    c,
                    '─' | '│' | '┌' | '┐' | '└' | '┘' | '━' | '=' | '-' | ':' | '+' | '*' | '.'
                )
            })
            .count();
        if left_art * 3 >= left_non_ws * 2 {
            return false;
        }
    }

    // 3. Fastfetch / system-info lines (e.g. "| <icon> : AMD Ryzen ... @ ... GHz", "GiB / ... GiB (...%)")
    let lower = trimmed.to_lowercase();
    let looks_like_fetch_stat = (trimmed.contains(" : ") || trimmed.starts_with("›"))
        && (lower.contains("ghz")
            || lower.contains("datetime")
            || lower.contains("[discrete]")
            || lower.contains("[integrated]")
            || lower.contains("gib /")
            || lower.contains("mib /")
            || lower.contains("btrfs")
            || lower.contains("ext4")
            || lower.contains("xfs")
            || lower.starts_with("os:")
            || lower.starts_with("kernel:")
            || lower.starts_with("host:")
            || lower.starts_with("uptime:"));

    if looks_like_fetch_stat {
        return false;
    }

    let is_fetch_banner = (lower.contains("hardware") && lower.contains("─"))
        || (lower.contains("software") && lower.contains("─"))
        || (lower.contains("appimage),")
            && lower.contains("flatpak),")
            && lower.contains("pacman)"));

    if is_fetch_banner {
        return false;
    }

    // 4. User exclusion rules (AppIDs and keywords)
    for appid in rules.excluded_appids {
        let id = appid.trim();
        if !id.is_empty() && trimmed.contains(id) {
            return false;
        }
    }

    for kw in rules.excluded_keywords {
        let k = kw.trim().to_lowercase();
        if !k.is_empty() && lower.contains(&k) {
            return false;
        }
    }

    true
}

pub fn parse_journal_logs(limit: usize, rules: &LogFilterRules<'_>) -> Vec<LogEntry> {
    let Ok(out) = Command::new("journalctl")
        .args([
            "--user",
            "-u",
            "steam-auto-proton.service",
            "-n",
            &limit.to_string(),
            "--no-pager",
            "-o",
            "short-iso",
        ])
        .output()
    else {
        return Vec::new();
    };

    let line_re = Regex::new(r"^(\S+)\s+\S+\s+[^:]+:\s*(.*)$").unwrap();
    let set_re = Regex::new(r"\[(WOULD )?SET\]").unwrap();
    let keep_re = Regex::new(r"\[(WOULD )?KEEP\]").unwrap();
    let skip_re = Regex::new(r"\[(WOULD )?SKIP\]").unwrap();
    let err_re = Regex::new(r"(?i)(error|failed|traceback|\[warn\])").unwrap();

    String::from_utf8_lossy(&out.stdout)
        .lines()
        .filter_map(|raw| {
            let line = raw.trim();
            if line.is_empty() || line.starts_with("-- ") {
                return None;
            }
            let (ts, msg) = match line_re.captures(line) {
                Some(c) => (
                    c.get(1).map(|m| m.as_str().to_string()).unwrap_or_default(),
                    c.get(2).map(|m| m.as_str().to_string()).unwrap_or_default(),
                ),
                None => (String::new(), line.to_string()),
            };

            if !should_keep_log_line(&msg, rules) {
                return None;
            }

            let kind = if set_re.is_match(&msg) {
                LogKind::Set
            } else if keep_re.is_match(&msg) {
                LogKind::Keep
            } else if skip_re.is_match(&msg) {
                LogKind::Skip
            } else if err_re.is_match(&msg) {
                LogKind::Err
            } else {
                LogKind::Info
            };
            Some(LogEntry {
                timestamp: ts,
                kind,
                message: msg,
            })
        })
        .collect()
}

// --- Optional Credits Image Scaling Slot (Uncomment when adding `image = "0.25"` to Cargo.toml) ---
// pub fn fit_credits_image_dimensions(orig_w: u32, orig_h: u32, max_w: u32, max_h: u32) -> (u32, u32) {
//     if orig_w == 0 || orig_h == 0 {
//         return (max_w, max_h);
//     }
//     let scale = (max_w as f64 / orig_w as f64)
//         .min(max_h as f64 / orig_h as f64)
//         .min(1.0);
//     (
//         ((orig_w as f64) * scale).round().max(1.0) as u32,
//         ((orig_h as f64) * scale).round().max(1.0) as u32,
//     )
// }