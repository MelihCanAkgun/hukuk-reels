-- Aşk Bahçesi engelleri (Clash of Clans'taki ağaç ve taşlar gibi): boş
-- yerlerde ara sıra ot, taş, dal, köstebek yuvası, mantar halkası çıkar;
-- dokunup temizleyen biraz altın kazanır. cleared_at dolu satır temizlenmiştir.
CREATE TABLE IF NOT EXISTS garden_obstacles (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 kind TEXT NOT NULL,
 variant INTEGER NOT NULL DEFAULT 0,
 x INTEGER NOT NULL,
 y INTEGER NOT NULL,
 spawned_at INTEGER NOT NULL,
 cleared_at INTEGER,
 cleared_by INTEGER
);
CREATE INDEX IF NOT EXISTS garden_obstacles_open ON garden_obstacles(cleared_at);
