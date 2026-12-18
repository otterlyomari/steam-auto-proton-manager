use std::collections::HashSet;

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum VdfValue {
    Str(String),
    Obj(Vec<(String, VdfValue)>),
}

#[derive(Debug, Clone)]
pub struct VdfDoc {
    pub roots: Vec<(String, VdfValue)>,
}

#[derive(Debug, Clone)]
pub struct CompatEntry {
    pub name: String,
    pub config: String,
    pub priority: String,
}

struct Parser<'a> {
    src: &'a str,
    pos: usize,
}

impl<'a> Parser<'a> {
    fn new(src: &'a str) -> Self {
        Self { src, pos: 0 }
    }

    fn peek(&self) -> Option<char> {
        self.src[self.pos..].chars().next()
    }

    fn bump(&mut self) -> Option<char> {
        let ch = self.peek()?;
        self.pos += ch.len_utf8();
        Some(ch)
    }

    fn skip_ws_and_comments(&mut self) {
        loop {
            while let Some(ch) = self.peek() {
                if ch.is_whitespace() {
                    self.bump();
                } else {
                    break;
                }
            }
            if self.src[self.pos..].starts_with("//") {
                while let Some(ch) = self.bump() {
                    if ch == '\n' {
                        break;
                    }
                }
            } else {
                break;
            }
        }
    }

    fn parse_quoted(&mut self) -> Result<String, String> {
        match self.bump() {
            Some('"') => {}
            other => return Err(format!("Expected '\"' at byte {}, got {:?}", self.pos, other)),
        }
        let mut out = String::new();
        while let Some(ch) = self.bump() {
            match ch {
                '"' => return Ok(out),
                '\\' => {
                    let esc = self.bump().ok_or("Unterminated escape in VDF string")?;
                    match esc {
                        'n' => out.push('\n'),
                        'r' => out.push('\r'),
                        't' => out.push('\t'),
                        '\\' => out.push('\\'),
                        '"' => out.push('"'),
                        other => {
                            out.push('\\');
                            out.push(other);
                        }
                    }
                }
                other => out.push(other),
            }
        }
        Err("Unterminated quoted string in VDF".into())
    }

    fn parse_bare_token(&mut self) -> Result<String, String> {
        let start = self.pos;
        while let Some(ch) = self.peek() {
            if ch.is_whitespace() || ch == '{' || ch == '}' || ch == '"' {
                break;
            }
            self.bump();
        }
        if self.pos == start {
            return Err(format!("Unexpected token at byte {}", self.pos));
        }
        Ok(self.src[start..self.pos].to_string())
    }

    fn parse_key(&mut self) -> Result<String, String> {
        self.skip_ws_and_comments();
        match self.peek() {
            Some('"') => self.parse_quoted(),
            Some('}') | None => Err("Unexpected EOF or '}' while expecting VDF key".into()),
            _ => self.parse_bare_token(),
        }
    }

    fn parse_value(&mut self) -> Result<VdfValue, String> {
        self.skip_ws_and_comments();
        match self.peek() {
            Some('{') => {
                self.bump();
                let mut entries = Vec::new();
                loop {
                    self.skip_ws_and_comments();
                    match self.peek() {
                        None => return Err("Unclosed '{' in VDF object".into()),
                        Some('}') => {
                            self.bump();
                            return Ok(VdfValue::Obj(entries));
                        }
                        _ => {
                            let k = self.parse_key()?;
                            let v = self.parse_value()?;
                            entries.push((k, v));
                        }
                    }
                }
            }
            Some('"') => Ok(VdfValue::Str(self.parse_quoted()?)),
            Some(_) => Ok(VdfValue::Str(self.parse_bare_token()?)),
            None => Err("Expected VDF value, got EOF".into()),
        }
    }

    fn parse_doc(&mut self) -> Result<VdfDoc, String> {
        let mut roots = Vec::new();
        loop {
            self.skip_ws_and_comments();
            if self.pos >= self.src.len() {
                break;
            }
            let k = self.parse_key()?;
            let v = self.parse_value()?;
            roots.push((k, v));
        }
        if roots.is_empty() {
            return Err("VDF document is empty".into());
        }
        Ok(VdfDoc { roots })
    }
}

pub fn parse_vdf(input: &str) -> Result<VdfDoc, String> {
    if input.trim().is_empty() {
        return Err("Empty VDF content".into());
    }
    Parser::new(input).parse_doc()
}

pub fn serialize_vdf(doc: &VdfDoc) -> String {
    let mut out = String::new();
    for (k, v) in &doc.roots {
        write_kv(&mut out, k, v, 0);
    }
    out
}

fn escape_vdf(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    for ch in s.chars() {
        match ch {
            '\\' => out.push_str("\\\\"),
            '"' => out.push_str("\\\""),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            c => out.push(c),
        }
    }
    out
}

fn write_kv(out: &mut String, key: &str, val: &VdfValue, indent: usize) {
    let pad = "\t".repeat(indent);
    match val {
        VdfValue::Str(s) => {
            out.push_str(&format!("{pad}\"{}\"\t\t\"{}\"\n", escape_vdf(key), escape_vdf(s)));
        }
        VdfValue::Obj(entries) => {
            out.push_str(&format!("{pad}\"{}\"\n{pad}{{\n", escape_vdf(key)));
            for (k, v) in entries {
                write_kv(out, k, v, indent + 1);
            }
            out.push_str(&format!("{pad}}}\n"));
        }
    }
}

fn ensure_obj<'a>(
    entries: &'a mut Vec<(String, VdfValue)>,
    key: &str,
) -> &'a mut Vec<(String, VdfValue)> {
    if let Some(pos) = entries.iter().position(|(k, _)| k.eq_ignore_ascii_case(key)) {
        if !matches!(entries[pos].1, VdfValue::Obj(_)) {
            entries[pos].1 = VdfValue::Obj(Vec::new());
        }
        match &mut entries[pos].1 {
            VdfValue::Obj(inner) => return inner,
            _ => unreachable!(),
        }
    }
    entries.push((key.to_string(), VdfValue::Obj(Vec::new())));
    match &mut entries.last_mut().unwrap().1 {
        VdfValue::Obj(inner) => inner,
        _ => unreachable!(),
    }
}

fn get_obj<'a>(entries: &'a [(String, VdfValue)], key: &str) -> Option<&'a [(String, VdfValue)]> {
    entries
        .iter()
        .find(|(k, _)| k.eq_ignore_ascii_case(key))
        .and_then(|(_, v)| match v {
            VdfValue::Obj(inner) => Some(inner.as_slice()),
            _ => None,
        })
}

impl VdfDoc {
    pub fn compat_mapping(&self) -> Option<&[(String, VdfValue)]> {
        let store = get_obj(&self.roots, "InstallConfigStore")?;
        let sw = get_obj(store, "Software")?;
        let valve = get_obj(sw, "Valve")?;
        let steam = get_obj(valve, "Steam")?;
        get_obj(steam, "CompatToolMapping")
    }

    pub fn get_compat_entry(&self, app_id: &str) -> Option<CompatEntry> {
        let map = self.compat_mapping()?;
        let entry = get_obj(map, app_id)?;
        let get_str = |field: &str| -> String {
            entry
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case(field))
                .and_then(|(_, v)| match v {
                    VdfValue::Str(s) => Some(s.clone()),
                    _ => None,
                })
                .unwrap_or_default()
        };
        Some(CompatEntry {
            name: get_str("name"),
            config: get_str("config"),
            priority: get_str("priority"),
        })
    }

    pub fn set_compat_entry(&mut self, app_id: &str, entry: CompatEntry) {
        let store = ensure_obj(&mut self.roots, "InstallConfigStore");
        let sw = ensure_obj(store, "Software");
        let valve = ensure_obj(sw, "Valve");
        let steam = ensure_obj(valve, "Steam");
        let map = ensure_obj(steam, "CompatToolMapping");

        let fields = vec![
            ("name".to_string(), VdfValue::Str(entry.name)),
            ("config".to_string(), VdfValue::Str(entry.config)),
            ("priority".to_string(), VdfValue::Str(entry.priority)),
        ];

        if let Some(pos) = map.iter().position(|(k, _)| k == app_id) {
            map[pos].1 = VdfValue::Obj(fields);
        } else {
            map.push((app_id.to_string(), VdfValue::Obj(fields)));
        }
    }

    pub fn validate_steam_config(&self) -> Result<(), String> {
        let Some(map) = self.compat_mapping() else {
            return Err("Missing InstallConfigStore.Software.Valve.Steam.CompatToolMapping".into());
        };
        let mut seen = HashSet::new();
        for (app_id, val) in map {
            if !seen.insert(app_id.as_str()) {
                return Err(format!("Duplicate AppID in CompatToolMapping: {app_id}"));
            }
            if !matches!(val, VdfValue::Obj(_)) {
                return Err(format!("CompatToolMapping entry {app_id} is not an object"));
            }
        }
        Ok(())
    }
}