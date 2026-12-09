-- Ortak Aşk Bahçesi yerleşimi: iki oyuncunun eşya taşımaları (son yazan
-- kazanır) ve ucuz yoklama için tek satırlık sürüm/sıfırlama tablosu.
-- Yalnız ekleme yapar; var olan tablolar ve satırlar değişmez.
CREATE TABLE IF NOT EXISTS garden_moves (
 uid TEXT PRIMARY KEY,
 x INTEGER NOT NULL,
 y INTEGER NOT NULL,
 at INTEGER NOT NULL,
 by_player INTEGER NOT NULL REFERENCES players(id)
);
CREATE TABLE IF NOT EXISTS garden_meta (
 id INTEGER PRIMARY KEY CHECK (id = 1),
 rev INTEGER NOT NULL DEFAULT 0,
 reset_at INTEGER NOT NULL DEFAULT 0
);
INSERT OR IGNORE INTO garden_meta(id, rev, reset_at) VALUES (1, 0, 0);
