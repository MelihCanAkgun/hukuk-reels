-- Fotoğraflı notlar (şipşak): mantar panoda 24 saat kalan fotoğraf + en çok
-- 20 karakterlik alt yazı (notes.text). Yalnız ekleme yapar; var olan hiçbir
-- tablo yeniden kurulmaz, hiçbir satır silinmez.
--  - notes.photo: fotoğrafın sürüm etiketi (NULL = yazılı not).
--  - notes.deleted: 0 panoda, 1 silindi, 2 fotoğraf yükleniyor (görünmez).
--  - note_photo_files: kopya başına bilgi. display = panoda görünen kopya,
--    edited = düzenlenmiş hâlin tam çözünürlüklü kopyası, original = galerideki
--    orijinal (pikselleri olduğu gibi; konum/EXIF temizlenmiş). edited ve
--    original yalnız Oyuncu 1'e (yönetici) indirilir.
--  - note_photo_parts: base64 metin, 1 MB'lık parçalar (D1 değer sınırı).
-- Not süresi dolunca ya da silinince kopyalar zamanlanmış görevde silinir.
ALTER TABLE notes ADD COLUMN photo TEXT;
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
