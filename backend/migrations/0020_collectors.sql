-- Aşk Bahçesi üreticileri (Clash of Clans toplayıcıları gibi): bahçedeki arı
-- kovanı bal, meyve ağacı ve kiraz meyve biriktirir; dokununca altına döner.
-- collected_at: birikimin sayıldığı an (yerleştirince ve toplayınca ilerler).
ALTER TABLE inventory ADD COLUMN collected_at INTEGER;
