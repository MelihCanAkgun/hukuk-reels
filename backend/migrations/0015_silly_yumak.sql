-- Silly Yumak (5. oyun). SQLite CHECK kısıtını değiştiremediği için iki skor
-- tablosu yeni kısıtla yeniden kurulur; satırlar birebir kopyalanır, hiçbir
-- veri silinmez. game_scores'un tetikleyicileri tabloyla birlikte düştüğü
-- için Silly Yumak adıyla yeniden yaratılır.
PRAGMA defer_foreign_keys = true;

CREATE TABLE game_scores_v2 (
 player_id INTEGER NOT NULL REFERENCES players(id),
 game TEXT NOT NULL CHECK (game IN ('flappy', 'subway', 'tower', 'yumak')),
 best INTEGER NOT NULL DEFAULT 0 CHECK (best >= 0),
 PRIMARY KEY (player_id, game)
);
INSERT INTO game_scores_v2(player_id, game, best) SELECT player_id, game, best FROM game_scores;
DROP TABLE game_scores;
ALTER TABLE game_scores_v2 RENAME TO game_scores;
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

CREATE TABLE weekly_scores_v2 (
 round_id INTEGER NOT NULL REFERENCES weekly_rounds(id) ON DELETE CASCADE,
 player_id INTEGER NOT NULL REFERENCES players(id),
 game TEXT NOT NULL CHECK (game IN ('block', 'flappy', 'subway', 'tower', 'yumak')),
 best INTEGER NOT NULL CHECK (best >= 0),
 updated INTEGER NOT NULL,
 PRIMARY KEY (round_id, player_id, game)
);
INSERT INTO weekly_scores_v2(round_id, player_id, game, best, updated)
 SELECT round_id, player_id, game, best, updated FROM weekly_scores;
DROP TABLE weekly_scores;
ALTER TABLE weekly_scores_v2 RENAME TO weekly_scores;

PRAGMA defer_foreign_keys = false;
