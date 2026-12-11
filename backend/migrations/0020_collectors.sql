-- Aşk Bahçesi üreticileri (Clash of Clans toplayıcıları gibi): bahçedeki arı
-- kovanı bal, meyve ağacı ve kiraz meyve biriktirir; dokununca altına döner.
-- collected_at: birikimin sayıldığı an (yerleştirince ve toplayınca ilerler).
ALTER TABLE inventory ADD COLUMN collected_at INTEGER;
-- Bu sürümden önce bahçeye konmuş üreticiler: birikim yayın anından başlar
-- (yoksa istemci hiç baloncuk göstermez, sunucuya da hiç sorulmazdı).
UPDATE inventory SET collected_at = CAST(strftime('%s', 'now') AS INTEGER) * 1000
  WHERE placed_uid IS NOT NULL AND collected_at IS NULL
  AND kind IN ('apiary', 'fruitTree', 'cherry');
