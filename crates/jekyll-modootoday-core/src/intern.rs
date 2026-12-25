use std::collections::HashMap;

/// Compact `u32`-indexed string arena keeping 100k-page site graphs RAM-bounded.
#[derive(Debug, Default, Clone)]
pub struct StringInterner {
    map: HashMap<String, u32>,
    items: Vec<String>,
}

impl StringInterner {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn with_capacity(cap: usize) -> Self {
        Self {
            map: HashMap::with_capacity(cap),
            items: Vec::with_capacity(cap),
        }
    }

    pub fn intern(&mut self, s: &str) -> u32 {
        if let Some(&id) = self.map.get(s) {
            return id;
        }
        let id = u32::try_from(self.items.len()).unwrap_or(u32::MAX);
        let owned = s.to_owned();
        self.items.push(owned.clone());
        self.map.insert(owned, id);
        id
    }

    pub fn get(&self, id: u32) -> Option<&str> {
        self.items.get(id as usize).map(String::as_str)
    }

    pub fn lookup(&self, s: &str) -> Option<u32> {
        self.map.get(s).copied()
    }

    pub fn len(&self) -> usize {
        self.items.len()
    }

    pub fn is_empty(&self) -> bool {
        self.items.is_empty()
    }
}
