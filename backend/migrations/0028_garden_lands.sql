
-- İki oyuncunun ortak, kalıcı arazileri.
CREATE TABLE IF NOT EXISTS garden_lands (
 id TEXT PRIMARY KEY,
 bought_at INTEGER NOT NULL,
 bought_by TEXT
);
