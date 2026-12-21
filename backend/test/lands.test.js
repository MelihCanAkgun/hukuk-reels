import {test} from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync, readdirSync} from 'node:fs';
import * as l from '../src/lands.js';

const read = file => readFileSync(new URL(file, import.meta.url), 'utf8');

test('Arazi fiyatları, konumları, seviyeleri ve çarpanları Dart ile aynı', () => {
  const src = read('../../lib/features/garden/garden_lands.dart');
  const rows = [...src.matchAll(/GardenLand\('([^']+)',\s*'([^']+)',\s*LandPerk\.(\w+),\s*(\d+),\s*(\d+),\s*price:\s*(\d+),\s*minLevel:\s*(\d+)/g)];
  assert.deepEqual(l.LANDS, rows.map(([,id,label,perk,col,row,price,minLevel]) =>
    ({id,label,perk,col:+col,row:+row,price:+price,minLevel:+minLevel})));
  for (const [name, value] of Object.entries({BaseW:l.BASE_W, ColW:l.COL_W, Row1:l.ROW1, Row2:l.ROW2,
    FertileMul:l.FERTILE_MUL, SunnyMul:l.SUNNY_MUL, CollectorBonusPct:l.COLLECTOR_BONUS_PCT})) {
    assert.equal(value, Number(src.match(new RegExp('kLand'+name+' = ([.0-9]+)'))[1]));
  }
  for (const [name, kinds] of Object.entries({Sunny:l.SUNNY_KINDS, Orchard:l.ORCHARD_KINDS, Blossom:l.BLOSSOM_KINDS})) {
    const block = src.match(new RegExp('kLand'+name+'Kinds = [{]([^}]*)'))[1];
    assert.deepEqual(kinds, new Set([...block.matchAll(/'(\w+)'/g)].map(m=>m[1])));
  }
  for (const [x,y,id] of [[463,1,null],[464,159,'meadow'],[623,160,'fertile'],[464,320,'creek'],
    [624,0,'sunny'],[624,319,'orchard'],[783,700,'blossom'],[784,320,null],[500,-1,null]])
    assert.equal(l.landAt(x,y)?.id ?? null,id);
});

test('Eski şema + 0001..0028, mevcut oyuncu ve bakiye korunur', () => {
  const db = new DatabaseSync(':memory:');
  const original = read('../schema.sql').split('CREATE TABLE IF NOT EXISTS avatars')[0]
    .replace(/ last_seen[^;]+?\n\);/, ');').replace('DEFAULT 0,\n);','DEFAULT 0\n);')
    .replace(/ delivery_status[^\n]+\n/, '').replace(',\n url TEXT, tag TEXT','');
  db.exec(original);
  db.exec("INSERT INTO players(id,name,token_hash) VALUES(1,'Ari','test')");
  const files = readdirSync(new URL('../migrations/',import.meta.url)).filter(f=>f.endsWith('.sql') && f<'0029').sort();
  assert.equal(files.length,28);
  for (const file of files) {
    if (file.startsWith('0028')) db.exec("INSERT INTO wallet_ledger(player,delta,reason,day,at) VALUES(1,400,'test','',1)");
    db.exec(read('../migrations/'+file));
  }
  assert.equal(db.prepare('SELECT name FROM players').get().name,'Ari');
  assert.equal(db.prepare('SELECT delta FROM wallet_ledger').get().delta,400);
  assert.deepEqual(db.prepare('SELECT * FROM garden_lands').all(),[]);
  db.close();
});
