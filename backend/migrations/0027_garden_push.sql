ALTER TABLE farm_jobs ADD COLUMN notified INTEGER NOT NULL DEFAULT 0;
ALTER TABLE inventory ADD COLUMN upgrade_notified INTEGER;
ALTER TABLE players ADD COLUMN garden_push_at INTEGER NOT NULL DEFAULT 0;
ALTER TABLE players ADD COLUMN garden_push INTEGER NOT NULL DEFAULT 1;
ALTER TABLE notifications ADD COLUMN url TEXT;
ALTER TABLE notifications ADD COLUMN tag TEXT;

UPDATE farm_jobs SET notified=1 WHERE ready_at <= CAST((julianday('now')-2440587.5)*86400000 AS INTEGER);
UPDATE inventory SET upgrade_notified=upgrade_until
 WHERE upgrade_until <= CAST((julianday('now')-2440587.5)*86400000 AS INTEGER);

-- Oyuncuların sessiz saat ve bekleme süreleri için olayların ayrı kopyaları.
CREATE TABLE IF NOT EXISTS garden_pending (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 player_id INTEGER NOT NULL REFERENCES players(id),
 ready INTEGER NOT NULL, product TEXT, qty INTEGER, kind TEXT, level INTEGER
);
CREATE INDEX IF NOT EXISTS garden_jobs_due ON farm_jobs(ready_at) WHERE notified=0;
CREATE INDEX IF NOT EXISTS garden_upgrades_due ON inventory(upgrade_until)
 WHERE upgrade_until IS NOT NULL AND upgrade_notified IS NOT upgrade_until;
