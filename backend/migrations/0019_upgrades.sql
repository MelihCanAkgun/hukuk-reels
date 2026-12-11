-- Aşk Bahçesi yükseltmeleri (Clash of Clans usulü): market eşyasının düzeyi,
-- süren yükseltmenin bitiş anı ve başlatan oyuncu. Düzey yükseltme başlarken
-- artar; upgrade_until geçene kadar eski düzey görünür (inşaat sürüyor).
ALTER TABLE inventory ADD COLUMN level INTEGER NOT NULL DEFAULT 1;
ALTER TABLE inventory ADD COLUMN upgrade_until INTEGER;
ALTER TABLE inventory ADD COLUMN upgrade_by INTEGER;
