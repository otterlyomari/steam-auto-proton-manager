#!/usr/bin/env python3
import json
import os
import re
import subprocess
import sys

from PyQt6.QtCore import Qt, QTimer
from PyQt6.QtWidgets import (
    QApplication,
    QComboBox,
    QFormLayout,
    QHBoxLayout,
    QHeaderView,
    QLabel,
    QLineEdit,
    QMainWindow,
    QMessageBox,
    QPushButton,
    QSpinBox,
    QTabWidget,
    QTableWidget,
    QTableWidgetItem,
    QVBoxLayout,
    QWidget,
)

CONFIG_PATH = os.path.expanduser("~/.config/steam-auto-proton/config.json")

DEFAULT_CONFIG = {
    "max_backups": 5,
    "rtsp_keywords": [
        "visual novel",
        "utawarerumono",
        "trails",
        "atelier",
        "neptunia",
        "danganronpa",
        "ys ",
        "kingdom hearts",
    ],
    "lina_keywords": ["lina"],
    "skip_appids": ["3245490"],
    "skip_keywords": [
        "saveeditor",
        "save editor",
        "slimevr",
        "wallpaper engine",
        "lossless scaling",
    ],
}


def load_config():
    if not os.path.exists(CONFIG_PATH):
        save_config(DEFAULT_CONFIG)
        return dict(DEFAULT_CONFIG)
    try:
        with open(CONFIG_PATH, "r", encoding="utf-8") as f:
            data = json.load(f)
        merged = dict(DEFAULT_CONFIG)
        merged.update(data)
        return merged
    except Exception:
        return dict(DEFAULT_CONFIG)


def save_config(cfg):
    os.makedirs(os.path.dirname(CONFIG_PATH), exist_ok=True)
    with open(CONFIG_PATH, "w", encoding="utf-8") as f:
        json.dump(cfg, f, indent=2)


def run_cmd(args):
    try:
        p = subprocess.run(args, capture_output=True, text=True, timeout=10)
        return p.returncode, p.stdout, p.stderr
    except Exception as e:
        return 1, "", str(e)


def parse_journal(limit=250):
    rc, out, err = run_cmd([
        "journalctl",
        "--user",
        "-u",
        "steam-auto-proton.service",
        "-n",
        str(limit),
        "--no-pager",
        "-o",
        "short-iso",
    ])
    rows = []
    for line in out.splitlines():
        if not line.strip() or line.startswith("-- "):
            continue
        m = re.match(r"^(\S+)\s+\S+\s+[^:]+:\s*(.*)$", line)
        ts, msg = (m.group(1), m.group(2)) if m else ("", line)
        kind = "INFO"
        if re.search(r"\[(WOULD )?SET\]", msg):
            kind = "SET"
        elif re.search(r"\[(WOULD )?KEEP\]", msg):
            kind = "KEEP"
        elif re.search(r"\[(WOULD )?SKIP\]", msg):
            kind = "SKIP"
        elif re.search(r"error|failed|traceback|\[warn\]", msg, re.I):
            kind = "ERR"
        rows.append((ts, kind, msg))
    if not rows and err.strip():
        rows.append(("", "ERR", err.strip()))
    return rows


class SteamProtonQtWindow(QMainWindow):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Steam Auto-Proton Manager (Qt)")
        self.resize(1020, 640)
        self.cfg = load_config()

        tabs = QTabWidget()
        self.setCentralWidget(tabs)

        tabs.addTab(self._build_logs_tab(), "Logs & Watcher")
        tabs.addTab(self._build_config_tab(), "Rules & Config")

        self.refresh_all()

        self.timer = QTimer(self)
        self.timer.timeout.connect(self.refresh_logs_only)
        self.timer.start(5000)

    def _build_logs_tab(self):
        w = QWidget()
        layout = QVBoxLayout(w)

        top_bar = QHBoxLayout()
        self.status_label = QLabel("Watcher: checking...")
        top_bar.addWidget(self.status_label)
        top_bar.addStretch()

        self.btn_dry_run = QPushButton("Dry-Run")
        self.btn_dry_run.clicked.connect(self.on_dry_run)
        top_bar.addWidget(self.btn_dry_run)

        self.btn_run_now = QPushButton("Trigger Service")
        self.btn_run_now.clicked.connect(self.on_trigger_service)
        top_bar.addWidget(self.btn_run_now)

        self.btn_refresh = QPushButton("Refresh")
        self.btn_refresh.clicked.connect(self.refresh_all)
        top_bar.addWidget(self.btn_refresh)
        layout.addLayout(top_bar)

        filter_bar = QHBoxLayout()
        self.search_input = QLineEdit()
        self.search_input.setPlaceholderText("Search game name, AppID, or Proton build...")
        self.search_input.textChanged.connect(self.refresh_logs_only)
        filter_bar.addWidget(self.search_input, stretch=2)

        self.kind_combo = QComboBox()
        self.kind_combo.addItems(["ALL", "SET", "KEEP", "SKIP", "ERR", "INFO"])
        self.kind_combo.currentTextChanged.connect(self.refresh_logs_only)
        filter_bar.addWidget(self.kind_combo)

        self.limit_combo = QComboBox()
        self.limit_combo.addItems(["100", "250", "500"])
        self.limit_combo.setCurrentText("250")
        self.limit_combo.currentTextChanged.connect(self.refresh_logs_only)
        filter_bar.addWidget(self.limit_combo)
        layout.addLayout(filter_bar)

        self.table = QTableWidget(0, 3)
        self.table.setHorizontalHeaderLabels(["Timestamp", "Type", "Message"])
        self.table.horizontalHeader().setSectionResizeMode(0, QHeaderView.ResizeMode.ResizeToContents)
        self.table.horizontalHeader().setSectionResizeMode(1, QHeaderView.ResizeMode.ResizeToContents)
        self.table.horizontalHeader().setSectionResizeMode(2, QHeaderView.ResizeMode.Stretch)
        self.table.setEditTriggers(QTableWidget.EditTrigger.NoEditTriggers)
        self.table.setSelectionBehavior(QTableWidget.SelectionBehavior.SelectRows)
        layout.addWidget(self.table)

        self.summary_label = QLabel("")
        layout.addWidget(self.summary_label)
        return w

    def _build_config_tab(self):
        w = QWidget()
        layout = QVBoxLayout(w)
        form = QFormLayout()

        self.spin_backups = QSpinBox()
        self.spin_backups.setRange(1, 50)
        self.spin_backups.setValue(int(self.cfg.get("max_backups", 5)))
        form.addRow("Max config.vdf backups:", self.spin_backups)

        self.edit_rtsp = QLineEdit(", ".join(self.cfg.get("rtsp_keywords", [])))
        form.addRow("RTSP keywords (comma-separated):", self.edit_rtsp)

        self.edit_lina = QLineEdit(", ".join(self.cfg.get("lina_keywords", [])))
        form.addRow("Lina keywords (comma-separated):", self.edit_lina)

        self.edit_skip_appids = QLineEdit(", ".join(self.cfg.get("skip_appids", [])))
        form.addRow("Skip AppIDs (comma-separated):", self.edit_skip_appids)

        self.edit_skip_kw = QLineEdit(", ".join(self.cfg.get("skip_keywords", [])))
        form.addRow("Skip utility keywords (comma-separated):", self.edit_skip_kw)

        layout.addLayout(form)

        note = QLabel(f"Config stored at: {CONFIG_PATH}")
        note.setStyleSheet("color: gray;")
        layout.addWidget(note)

        btns = QHBoxLayout()
        btns.addStretch()
        btn_reset = QPushButton("Reset Defaults")
        btn_reset.clicked.connect(self.on_reset_defaults)
        btns.addWidget(btn_reset)

        btn_save = QPushButton("Save Config")
        btn_save.clicked.connect(self.on_save_config)
        btns.addWidget(btn_save)
        layout.addLayout(btns)
        layout.addStretch()
        return w

    @staticmethod
    def _split_csv(text):
        return [item.strip() for item in text.split(",") if item.strip()]

    def on_save_config(self):
        self.cfg = {
            "max_backups": int(self.spin_backups.value()),
            "rtsp_keywords": [x.lower() for x in self._split_csv(self.edit_rtsp.text())],
            "lina_keywords": [x.lower() for x in self._split_csv(self.edit_lina.text())],
            "skip_appids": self._split_csv(self.edit_skip_appids.text()),
            "skip_keywords": [x.lower() for x in self._split_csv(self.edit_skip_kw.text())],
        }
        save_config(self.cfg)
        QMessageBox.information(self, "Saved", f"Configuration saved to {CONFIG_PATH}")

    def on_reset_defaults(self):
        self.cfg = dict(DEFAULT_CONFIG)
        save_config(self.cfg)
        self.spin_backups.setValue(self.cfg["max_backups"])
        self.edit_rtsp.setText(", ".join(self.cfg["rtsp_keywords"]))
        self.edit_lina.setText(", ".join(self.cfg["lina_keywords"]))
        self.edit_skip_appids.setText(", ".join(self.cfg["skip_appids"]))
        self.edit_skip_kw.setText(", ".join(self.cfg["skip_keywords"]))
        QMessageBox.information(self, "Reset", "Restored default settings.")

    def refresh_all(self):
        _, path_state, _ = run_cmd(["systemctl", "--user", "is-active", "steam-auto-proton.path"])
        rc_steam, _, _ = run_cmd(["pgrep", "-x", "steam"])
        steam_state = "running" if rc_steam == 0 else "closed"
        self.status_label.setText(f"Path watcher: {path_state.strip() or 'unknown'}  |  Steam: {steam_state}")
        self.refresh_logs_only()

    def refresh_logs_only(self):
        limit = int(self.limit_combo.currentText())
        kind_filter = self.kind_combo.currentText()
        query = self.search_input.text().strip().lower()

        raw_rows = parse_journal(limit=limit)
        filtered = []
        counts = {"SET": 0, "KEEP": 0, "SKIP": 0, "ERR": 0, "INFO": 0}
        for ts, kind, msg in raw_rows:
            counts[kind] = counts.get(kind, 0) + 1
            if kind_filter != "ALL" and kind != kind_filter:
                continue
            if query and query not in msg.lower() and query not in ts.lower():
                continue
            filtered.append((ts, kind, msg))

        self.table.setRowCount(len(filtered))
        for r_idx, (ts, kind, msg) in enumerate(filtered):
            c_ts = QTableWidgetItem(ts)
            c_kind = QTableWidgetItem(kind)
            c_kind.setTextAlignment(Qt.AlignmentFlag.AlignCenter)
            c_msg = QTableWidgetItem(msg)
            self.table.setItem(r_idx, 0, c_ts)
            self.table.setItem(r_idx, 1, c_kind)
            self.table.setItem(r_idx, 2, c_msg)

        self.summary_label.setText(
            f"Showing {len(filtered)} rows  |  SET: {counts['SET']}  |  KEEP: {counts['KEEP']}  |  SKIP: {counts['SKIP']}  |  ERR: {counts['ERR']}"
        )

    def on_dry_run(self):
        script_path = os.path.expanduser("~/.local/bin/steam-auto-proton.py")
        if not os.path.exists(script_path):
            QMessageBox.warning(self, "Missing Script", f"Not found: {script_path}")
            return
        rc, out, err = run_cmd(["python3", script_path, "--dry-run"])
        text = out if out.strip() else err
        QMessageBox.information(self, "Dry-Run Preview", text[-2500:] if len(text) > 2500 else text or "No output.")

    def on_trigger_service(self):
        rc, _, err = run_cmd(["systemctl", "--user", "start", "steam-auto-proton.service"])
        if rc != 0:
            QMessageBox.warning(self, "Service Trigger", err.strip() or "Service returned non-zero status.")
        self.refresh_all()


def main():
    app = QApplication(sys.argv)
    win = SteamProtonQtWindow()
    win.show()
    sys.exit(app.exec())


if __name__ == "__main__":
    main()
