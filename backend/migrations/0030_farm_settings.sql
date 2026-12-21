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
-- Özel siparişin kimliği (ORDER_THEMES); null: olağan sipariş.
ALTER TABLE farm_orders ADD COLUMN theme TEXT;
