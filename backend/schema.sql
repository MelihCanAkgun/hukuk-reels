CREATE TABLE IF NOT EXISTS players (
 id INTEGER PRIMARY KEY CHECK (id IN (1, 2)),
 token_hash TEXT NOT NULL UNIQUE,
 name TEXT NOT NULL,
 active INTEGER NOT NULL DEFAULT 0,
 best INTEGER NOT NULL DEFAULT 0 CHECK (best >= 0),
 last_message INTEGER NOT NULL DEFAULT 0,
 last_seen INTEGER NOT NULL DEFAULT 0,
 garden_push_at INTEGER NOT NULL DEFAULT 0,
 garden_push INTEGER NOT NULL DEFAULT 1
);
CREATE TABLE IF NOT EXISTS subscriptions (
 endpoint TEXT PRIMARY KEY,
 player_id INTEGER NOT NULL REFERENCES players(id),
 subscription TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS notifications (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 player_id INTEGER NOT NULL REFERENCES players(id),
 title TEXT NOT NULL,
 body TEXT NOT NULL,
 created INTEGER NOT NULL DEFAULT (unixepoch()),
 attempted INTEGER NOT NULL DEFAULT 0,
 attempts INTEGER NOT NULL DEFAULT 0,
 delivery_status TEXT NOT NULL DEFAULT 'pending',
 sent INTEGER NOT NULL DEFAULT 0,
 url TEXT, tag TEXT
);
CREATE INDEX IF NOT EXISTS pending_notifications ON notifications(sent, created);
CREATE TRIGGER IF NOT EXISTS score_overtaken AFTER UPDATE OF best ON players
WHEN NEW.best > OLD.best
BEGIN
 INSERT INTO notifications(player_id, title, body)
 SELECT id, 'Lider değişti! 🏆', NEW.name || ' senin skorunu geçti! Yeni rekor: ' || NEW.best
 FROM players
 WHERE id != NEW.id AND active = 1 AND OLD.best <= best AND NEW.best > best;
END;
CREATE TABLE IF NOT EXISTS avatars (
 player_id INTEGER PRIMARY KEY REFERENCES players(id),
 data TEXT NOT NULL,
 version TEXT NOT NULL,
 updated INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS avatar_full (
 player_id INTEGER PRIMARY KEY REFERENCES players(id),
 version TEXT NOT NULL,
 size INTEGER NOT NULL,
 width INTEGER NOT NULL,
 height INTEGER NOT NULL,
 parts INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS avatar_full_parts (
 player_id INTEGER NOT NULL REFERENCES players(id),
 version TEXT NOT NULL,
 part INTEGER NOT NULL,
 data TEXT NOT NULL,
 PRIMARY KEY (player_id, version, part)
);
CREATE TABLE IF NOT EXISTS trips (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 player_id INTEGER NOT NULL REFERENCES players(id),
 destination TEXT NOT NULL,
 arrival INTEGER NOT NULL,
 created INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS trips_arrival ON trips(arrival);
CREATE TABLE IF NOT EXISTS notes (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 player_id INTEGER NOT NULL REFERENCES players(id),
 text TEXT NOT NULL,
 created INTEGER NOT NULL,
 deleted INTEGER NOT NULL DEFAULT 0,
 photo TEXT
);
CREATE INDEX IF NOT EXISTS notes_created ON notes(created);
-- Fotoğraflı notların kopyaları (0016_note_photos.sql).
CREATE TABLE IF NOT EXISTS note_photo_files (
 note_id INTEGER NOT NULL,
 kind TEXT NOT NULL CHECK (kind IN ('display', 'edited', 'original')),
 type TEXT NOT NULL CHECK (type IN ('jpeg', 'png')),
 size INTEGER NOT NULL,
 width INTEGER NOT NULL,
 height INTEGER NOT NULL,
 parts INTEGER NOT NULL,
 PRIMARY KEY (note_id, kind)
);
CREATE TABLE IF NOT EXISTS note_photo_parts (
 note_id INTEGER NOT NULL,
 kind TEXT NOT NULL,
 part INTEGER NOT NULL,
 data TEXT NOT NULL,
 PRIMARY KEY (note_id, kind, part)
);
CREATE TABLE IF NOT EXISTS block_season_archive (
 season INTEGER NOT NULL,
 player_id INTEGER NOT NULL REFERENCES players(id),
 best INTEGER NOT NULL,
 archived INTEGER NOT NULL DEFAULT (unixepoch()),
 PRIMARY KEY (season, player_id)
);
CREATE TABLE IF NOT EXISTS game_scores (
 player_id INTEGER NOT NULL REFERENCES players(id),
 game TEXT NOT NULL CHECK (game IN ('flappy', 'subway', 'tower', 'yumak')),
 best INTEGER NOT NULL DEFAULT 0 CHECK (best >= 0),
 PRIMARY KEY (player_id, game)
);
CREATE TRIGGER IF NOT EXISTS game_score_first AFTER INSERT ON game_scores
WHEN NEW.best > 0
BEGIN
 INSERT INTO notifications(player_id, title, body)
 SELECT p.id, 'Lider değişti! 🏆', me.name || ', ' ||
  CASE NEW.game WHEN 'flappy' THEN 'Flappy Silly Cat' WHEN 'subway' THEN 'Subway Silly' WHEN 'yumak' THEN 'Silly Yumak' ELSE 'Adliye Kulesi' END ||
  ' sıralamasında seni geçti! Yeni rekor: ' || NEW.best || CASE NEW.game WHEN 'tower' THEN ' kat' ELSE '' END
 FROM players p JOIN players me ON me.id = NEW.player_id
 WHERE p.id != NEW.player_id AND p.active = 1
  AND NEW.best > COALESCE((SELECT g.best FROM game_scores g WHERE g.player_id = p.id AND g.game = NEW.game), 0);
END;
CREATE TRIGGER IF NOT EXISTS game_score_overtaken AFTER UPDATE OF best ON game_scores
WHEN NEW.best > OLD.best
BEGIN
 INSERT INTO notifications(player_id, title, body)
 SELECT p.id, 'Lider değişti! 🏆', me.name || ', ' ||
  CASE NEW.game WHEN 'flappy' THEN 'Flappy Silly Cat' WHEN 'subway' THEN 'Subway Silly' WHEN 'yumak' THEN 'Silly Yumak' ELSE 'Adliye Kulesi' END ||
  ' sıralamasında seni geçti! Yeni rekor: ' || NEW.best || CASE NEW.game WHEN 'tower' THEN ' kat' ELSE '' END
 FROM players p JOIN players me ON me.id = NEW.player_id
 WHERE p.id != NEW.player_id AND p.active = 1
  AND OLD.best <= COALESCE((SELECT g.best FROM game_scores g WHERE g.player_id = p.id AND g.game = NEW.game), 0)
  AND NEW.best > COALESCE((SELECT g.best FROM game_scores g WHERE g.player_id = p.id AND g.game = NEW.game), 0);
END;
CREATE TABLE IF NOT EXISTS sessions (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 player_id INTEGER NOT NULL REFERENCES players(id),
 started INTEGER NOT NULL,
 last INTEGER NOT NULL,
 device TEXT NOT NULL DEFAULT 'other',
 area TEXT NOT NULL DEFAULT 'other'
);
CREATE INDEX IF NOT EXISTS sessions_player ON sessions(player_id, id);
CREATE INDEX IF NOT EXISTS sessions_last ON sessions(last);
CREATE TABLE IF NOT EXISTS usage (
 player_id INTEGER NOT NULL REFERENCES players(id),
 day INTEGER NOT NULL,
 area TEXT NOT NULL,
 seconds INTEGER NOT NULL DEFAULT 0 CHECK (seconds >= 0),
 PRIMARY KEY (player_id, day, area)
);
CREATE TABLE IF NOT EXISTS films (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 tmdb_id INTEGER NOT NULL UNIQUE,
 imdb_id TEXT,
 title TEXT NOT NULL,
 original_title TEXT NOT NULL DEFAULT '',
 year INTEGER,
 runtime INTEGER,
 genres TEXT NOT NULL DEFAULT '[]',
 overview TEXT NOT NULL DEFAULT '',
 poster TEXT,
 tmdb_rating REAL,
 imdb_rating REAL,
 providers TEXT NOT NULL DEFAULT '[]',
 added_by INTEGER NOT NULL REFERENCES players(id),
 added INTEGER NOT NULL,
 watched INTEGER,
 watched_by INTEGER REFERENCES players(id),
 watch_notified INTEGER NOT NULL DEFAULT 0,
 info_updated INTEGER NOT NULL,
 kind TEXT NOT NULL DEFAULT 'movie',
 show_id INTEGER,
 show_title TEXT,
 season INTEGER,
 episode INTEGER,
 still TEXT
);
CREATE INDEX IF NOT EXISTS films_added ON films(added_by, added);
CREATE UNIQUE INDEX IF NOT EXISTS films_episode ON films(show_id, season, episode) WHERE kind = 'episode';
CREATE TABLE IF NOT EXISTS film_ratings (
 film_id INTEGER NOT NULL REFERENCES films(id) ON DELETE CASCADE,
 player_id INTEGER NOT NULL REFERENCES players(id),
 hearts INTEGER NOT NULL CHECK (hearts BETWEEN 1 AND 5),
 comment TEXT NOT NULL DEFAULT '',
 updated INTEGER NOT NULL,
 -- Rating in half hearts (1–10); NULL on old rows means hearts * 2.
 halves INTEGER CHECK (halves BETWEEN 1 AND 10),
 PRIMARY KEY (film_id, player_id)
);
CREATE TABLE IF NOT EXISTS film_replies (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 film_id INTEGER NOT NULL REFERENCES films(id) ON DELETE CASCADE,
 review_by INTEGER NOT NULL REFERENCES players(id),
 player_id INTEGER NOT NULL REFERENCES players(id),
 text TEXT NOT NULL,
 created INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS film_replies_film ON film_replies(film_id, id);
CREATE TABLE IF NOT EXISTS film_likes (
 film_id INTEGER NOT NULL REFERENCES films(id) ON DELETE CASCADE,
 target TEXT NOT NULL,
 player_id INTEGER NOT NULL REFERENCES players(id),
 liked INTEGER NOT NULL DEFAULT 1,
 created INTEGER NOT NULL,
 PRIMARY KEY (film_id, target, player_id)
);
CREATE TABLE IF NOT EXISTS film_digest (
 player_id INTEGER PRIMARY KEY REFERENCES players(id),
 notified INTEGER NOT NULL,
 last_film INTEGER NOT NULL,
 notification_id INTEGER
);

CREATE TABLE IF NOT EXISTS weekly_rounds (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 started_by INTEGER NOT NULL REFERENCES players(id),
 started INTEGER NOT NULL,
 ends INTEGER NOT NULL,
 trophy INTEGER NOT NULL DEFAULT 0,
 winner INTEGER REFERENCES players(id),
 wins1 INTEGER NOT NULL DEFAULT 0,
 wins2 INTEGER NOT NULL DEFAULT 0,
 coin INTEGER NOT NULL DEFAULT 0,
 decided INTEGER,
 detail TEXT NOT NULL DEFAULT '[]',
 seen1 INTEGER NOT NULL DEFAULT 0,
 seen2 INTEGER NOT NULL DEFAULT 0,
 reminded INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS weekly_scores (
 round_id INTEGER NOT NULL REFERENCES weekly_rounds(id) ON DELETE CASCADE,
 player_id INTEGER NOT NULL REFERENCES players(id),
 game TEXT NOT NULL CHECK (game IN ('block', 'flappy', 'subway', 'tower', 'yumak')),
 best INTEGER NOT NULL CHECK (best >= 0),
 updated INTEGER NOT NULL,
 PRIMARY KEY (round_id, player_id, game)
);
CREATE TABLE IF NOT EXISTS swipe_sessions (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 started_by INTEGER NOT NULL REFERENCES players(id),
 created INTEGER NOT NULL,
 status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'done', 'cancelled')),
 finished INTEGER,
 nudged INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS swipe_cards (
 session_id INTEGER NOT NULL REFERENCES swipe_sessions(id) ON DELETE CASCADE,
 pos INTEGER NOT NULL,
 film_id INTEGER,
 tmdb_id INTEGER NOT NULL,
 suggested INTEGER NOT NULL DEFAULT 0,
 title TEXT NOT NULL,
 original_title TEXT NOT NULL DEFAULT '',
 year INTEGER,
 runtime INTEGER,
 genres TEXT NOT NULL DEFAULT '[]',
 overview TEXT NOT NULL DEFAULT '',
 poster TEXT,
 tmdb_rating REAL,
 imdb_rating REAL,
 show_title TEXT,
 season INTEGER,
 episode INTEGER,
 PRIMARY KEY (session_id, pos)
);
CREATE TABLE IF NOT EXISTS swipe_votes (
 session_id INTEGER NOT NULL REFERENCES swipe_sessions(id) ON DELETE CASCADE,
 pos INTEGER NOT NULL,
 player_id INTEGER NOT NULL REFERENCES players(id),
 vote INTEGER NOT NULL CHECK (vote IN (0, 1, 2)),
 PRIMARY KEY (session_id, pos, player_id)
);
-- Ortak Aşk Bahçesi yerleşimi (0017_garden_layout.sql).
CREATE TABLE IF NOT EXISTS garden_moves (
 uid TEXT PRIMARY KEY,
 x INTEGER NOT NULL,
 y INTEGER NOT NULL,
 at INTEGER NOT NULL,
 by_player INTEGER NOT NULL REFERENCES players(id),
 kind TEXT,
 variant INTEGER,
 dir INTEGER
);
CREATE TABLE IF NOT EXISTS garden_meta (
 id INTEGER PRIMARY KEY CHECK (id = 1),
 rev INTEGER NOT NULL DEFAULT 0,
 reset_at INTEGER NOT NULL DEFAULT 0
);
INSERT OR IGNORE INTO garden_meta(id, rev, reset_at) VALUES (1, 0, 0);
-- Ortak kumbara, çanta ve bitkiler (0018_wallet.sql; garden_moves kind/variant yukarıda).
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
 placed_uid TEXT UNIQUE,
 level INTEGER NOT NULL DEFAULT 1,
 upgrade_until INTEGER,
 upgrade_by INTEGER,
 collected_at INTEGER,
 free INTEGER NOT NULL DEFAULT 0,
 stash_dir INTEGER,
 upgrade_notified INTEGER
);
-- Envantere sahiplenilen köy eşyaları (köydeki kopyası gizlenir; 0023).
CREATE TABLE IF NOT EXISTS garden_adopted (
 uid TEXT PRIMARY KEY,
 inv_id INTEGER NOT NULL,
 at INTEGER NOT NULL
);
-- Bahçedeki bitkiler: waterings sulama zamanlarının JSON dizisi (ms).
CREATE TABLE IF NOT EXISTS garden_plants (
 uid TEXT PRIMARY KEY,
 kind TEXT NOT NULL,
 planted_at INTEGER NOT NULL,
 waterings TEXT NOT NULL
);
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

-- Güncel farm_jobs ve farm_orders (0030: theme) şemaları önce kurulur.
-- Aşağıdaki 0026 bloğu aynen korunur.
CREATE TABLE IF NOT EXISTS farm_orders (
 slot INTEGER PRIMARY KEY, items TEXT NOT NULL, gold INTEGER NOT NULL,
 charm INTEGER NOT NULL, ready_at INTEGER NOT NULL, theme TEXT
);
CREATE TABLE IF NOT EXISTS farm_jobs (
 uid TEXT PRIMARY KEY, recipe TEXT NOT NULL, started_at INTEGER NOT NULL,
 ready_at INTEGER NOT NULL, watered INTEGER NOT NULL DEFAULT 0,
 yield INTEGER NOT NULL, by_player INTEGER NOT NULL,
 notified INTEGER NOT NULL DEFAULT 0
);

-- İki oyuncunun ortak çiftliği
CREATE TABLE IF NOT EXISTS farm_jobs (
 uid TEXT PRIMARY KEY, recipe TEXT NOT NULL, started_at INTEGER NOT NULL,
 ready_at INTEGER NOT NULL, watered INTEGER NOT NULL DEFAULT 0,
 yield INTEGER NOT NULL, by_player INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS farm_goods (
 good TEXT PRIMARY KEY, qty INTEGER NOT NULL CHECK (qty >= 0)
);
CREATE TABLE IF NOT EXISTS farm_orders (
 slot INTEGER PRIMARY KEY, items TEXT NOT NULL, gold INTEGER NOT NULL,
 charm INTEGER NOT NULL, ready_at INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS farm_meta (
 id INTEGER PRIMARY KEY CHECK (id = 1), xp INTEGER NOT NULL DEFAULT 0
);
INSERT OR IGNORE INTO farm_meta(id) VALUES (1);

-- Oyuncuların sessiz saat ve bekleme süreleri için olayların ayrı kopyaları.
CREATE TABLE IF NOT EXISTS garden_pending (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 player_id INTEGER NOT NULL REFERENCES players(id),
 ready INTEGER NOT NULL, product TEXT, qty INTEGER, kind TEXT, level INTEGER
);
CREATE INDEX IF NOT EXISTS garden_jobs_due ON farm_jobs(ready_at) WHERE notified=0;
CREATE INDEX IF NOT EXISTS garden_upgrades_due ON inventory(upgrade_until)
 WHERE upgrade_until IS NOT NULL AND upgrade_notified IS NOT upgrade_until;

-- İki oyuncunun ortak, kalıcı arazileri.
CREATE TABLE IF NOT EXISTS garden_lands (
 id TEXT PRIMARY KEY,
 bought_at INTEGER NOT NULL,
 bought_by TEXT
);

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

-- Bahçe ayarları, özel siparişler ve tüccar. Yalnız ekler.
-- Satır yoksa varsayılanlar geçerlidir (farm_rules.js FARM_SETTINGS).
CREATE TABLE IF NOT EXISTS farm_settings (
 id INTEGER PRIMARY KEY CHECK (id = 1),
 season TEXT NOT NULL, weather TEXT NOT NULL, fruit TEXT NOT NULL, orders TEXT NOT NULL,
 merchant INTEGER NOT NULL, by_player INTEGER NOT NULL, at INTEGER NOT NULL
);
-- Son görülen uğrayış. until geçince tüccar yoldadır, next_at'te döner.
-- notified: next_at'teki geliş bildirildi mi.
CREATE TABLE IF NOT EXISTS farm_merchant (
 id INTEGER PRIMARY KEY CHECK (id = 1), trip INTEGER NOT NULL,
 at INTEGER NOT NULL, until INTEGER NOT NULL, next_at INTEGER NOT NULL,
 notified INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS farm_offers (
 trip INTEGER NOT NULL, idx INTEGER NOT NULL, good TEXT NOT NULL, qty INTEGER NOT NULL,
 price INTEGER NOT NULL, deal INTEGER NOT NULL, needed INTEGER NOT NULL, by_player INTEGER,
 PRIMARY KEY (trip, idx)
);
