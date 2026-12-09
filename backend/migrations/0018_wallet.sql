-- Ortak kumbara, market çantası ve büyüyen bitkiler. Bakiye = SUM(delta),
-- hiçbir zaman eksiye düşmez (satın alma tek deyimde bakiyeyi denetler).
-- ref: istemcinin tekrar gönderdiği kazanç kimliği ya da alış/satış eşleştirme
-- anahtarı (aynı kimlik iki kez işlenmez).
CREATE TABLE IF NOT EXISTS wallet_ledger (
 id INTEGER PRIMARY KEY,
 player INTEGER NOT NULL,
 delta INTEGER NOT NULL,
 reason TEXT NOT NULL,
 day TEXT NOT NULL,
 at INTEGER NOT NULL,
 ref TEXT
);
CREATE UNIQUE INDEX IF NOT EXISTS wallet_ledger_ref ON wallet_ledger(ref) WHERE ref IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS wallet_ledger_daily ON wallet_ledger(player, day) WHERE reason = 'earn:daily';
CREATE INDEX IF NOT EXISTS wallet_ledger_day ON wallet_ledger(player, day);
CREATE TABLE IF NOT EXISTS inventory (
 id INTEGER PRIMARY KEY,
 kind TEXT NOT NULL,
 variant INTEGER NOT NULL DEFAULT 0,
 price INTEGER NOT NULL,
 bought_by INTEGER NOT NULL,
 at INTEGER NOT NULL,
 placed_uid TEXT UNIQUE
);
-- Bahçedeki bitkiler: waterings sulama zamanlarının JSON dizisi (ms).
CREATE TABLE IF NOT EXISTS garden_plants (
 uid TEXT PRIMARY KEY,
 kind TEXT NOT NULL,
 planted_at INTEGER NOT NULL,
 waterings TEXT NOT NULL
);
-- 'shop-' uid'li taşıma satın alınmış eşyanın türünü ve varyantını taşır.
ALTER TABLE garden_moves ADD COLUMN kind TEXT;
ALTER TABLE garden_moves ADD COLUMN variant INTEGER;
