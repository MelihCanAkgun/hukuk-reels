-- Büyük çiftlik güncellemesi: atölye kuyruğu, ziyaretçiler, balon, görevler.
-- Yalnız ekler. Tek taşınan şey, farm_jobs içindeki atölye işleridir.
-- id tekrar kullanılmaz: hızlandırma isteği eski işin yerine geçen yeni işe dokunmasın.
CREATE TABLE IF NOT EXISTS farm_queue (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 uid TEXT NOT NULL, recipe TEXT NOT NULL, started_at INTEGER NOT NULL,
 ready_at INTEGER NOT NULL, yield INTEGER NOT NULL, by_player INTEGER NOT NULL,
 notified INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX IF NOT EXISTS farm_queue_uid ON farm_queue(uid, ready_at);
-- qty=0: yuva boş, at anında yeni ziyaretçi gelir.
CREATE TABLE IF NOT EXISTS farm_visitors (
 slot INTEGER PRIMARY KEY, who TEXT NOT NULL, good TEXT NOT NULL, qty INTEGER NOT NULL,
 gold INTEGER NOT NULL, charm INTEGER NOT NULL, at INTEGER NOT NULL, until INTEGER NOT NULL
);
-- until geçince balon gitmiştir. Dolan balonda until gidiş anına çekilir.
CREATE TABLE IF NOT EXISTS farm_balloon (
 id INTEGER PRIMARY KEY CHECK (id = 1), trip INTEGER NOT NULL,
 at INTEGER NOT NULL, until INTEGER NOT NULL,
 bonus_gold INTEGER NOT NULL, bonus_charm INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS farm_crates (
 trip INTEGER NOT NULL, idx INTEGER NOT NULL, good TEXT NOT NULL, qty INTEGER NOT NULL,
 gold INTEGER NOT NULL, charm INTEGER NOT NULL, by_player INTEGER,
 PRIMARY KEY (trip, idx)
);
-- Yuvanın son siparişi: yenisi aynı ürünü istemesin.
CREATE TABLE IF NOT EXISTS farm_order_last (
 slot INTEGER PRIMARY KEY, items TEXT NOT NULL
);
-- Görev sayaçları: toplam ve Istanbul gününe göre.
CREATE TABLE IF NOT EXISTS farm_stats (
 key TEXT PRIMARY KEY, n INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS farm_day_stats (
 day TEXT NOT NULL, key TEXT NOT NULL, n INTEGER NOT NULL DEFAULT 0,
 PRIMARY KEY (day, key)
);
-- Günün görevleri ilk görüldüğü anda sabitlenir (seviye artınca hedef kaymaz).
CREATE TABLE IF NOT EXISTS farm_daily (
 day TEXT PRIMARY KEY, quests TEXT NOT NULL, chest_gold INTEGER NOT NULL
);
-- Alınan ödüller: story:4, daily:2026-12-22:1, chest:2026-12-22, badge:harvest:0.
CREATE TABLE IF NOT EXISTS farm_claims (
 id TEXT PRIMARY KEY, gold INTEGER NOT NULL, by_player INTEGER NOT NULL, at INTEGER NOT NULL
);
-- Süren işlemin koşulu tuttuysa tek satır taşır. Aynı batch sonunda boşalır.
CREATE TABLE IF NOT EXISTS farm_ops (
 id INTEGER PRIMARY KEY CHECK (id = 1)
);
INSERT INTO farm_queue(uid,recipe,started_at,ready_at,yield,by_player,notified)
 SELECT uid,recipe,started_at,ready_at,yield,by_player,notified FROM farm_jobs
 WHERE recipe IN ('flour','roastedCorn','tomatoSoup','bread','carrotCake','strawberryCake','pumpkinPie')
 ORDER BY ready_at, uid;
DELETE FROM farm_jobs
 WHERE recipe IN ('flour','roastedCorn','tomatoSoup','bread','carrotCake','strawberryCake','pumpkinPie');
