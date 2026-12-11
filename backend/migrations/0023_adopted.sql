-- Köyle gelen eşyalar ilk kez yükseltilince ya da çantaya alınınca
-- envantere "sahiplenilir": köydeki kopyası bu tabloyla gizlenir, yerine aynı
-- yerde bir market eşyası (shop-<id>) durur. Bahçe sıfırlansa da kalır (eşya
-- çantaya döner, köyde ikinci kopyası çıkmaz).
CREATE TABLE IF NOT EXISTS garden_adopted (
  uid TEXT PRIMARY KEY,
  inv_id INTEGER NOT NULL,
  at INTEGER NOT NULL
);
-- Bedava gelen (sahiplenilen) eşya: satışta alış fiyatı geri ödenmez.
ALTER TABLE inventory ADD COLUMN free INTEGER NOT NULL DEFAULT 0;
