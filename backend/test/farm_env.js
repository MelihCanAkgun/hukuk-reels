// Çiftlik testlerinin ortak kurulumu: bellekte veritabanı ve gerçek Worker.
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import worker, {tokenHash} from '../src/worker.js';

const tokens = ['a'.repeat(43), 'b'.repeat(43)];
export const testToken = 'c'.repeat(43);
const realNow = Date.now;
export const BASE = Date.UTC(2026, 11, 9, 9, 0, 0);
/** null: gerçek saat. */
export const setNow = ms => { Date.now = ms === null ? realNow : () => ms; };
export const dart = f => readFileSync(new URL('../../' + f, import.meta.url), 'utf8');

export async function setup() {
  let hook;
  const beforeBatch = fn => { hook = fn; };
  setNow(BASE);
  const db = new DatabaseSync(':memory:');
  db.exec(readFileSync(new URL('../schema.sql', import.meta.url), 'utf8'));
  for (let i = 0; i < 2; i++)
    db.prepare('INSERT INTO players(id, token_hash, name, active) VALUES (?, ?, ?, 1)')
      .run(i + 1, await tokenHash(tokens[i]), ['mqcan', 'ari'][i]);
  const env = {
    APP_ORIGIN: 'https://app.example', APP_URL: 'https://app.example/',
    TEST_PLAYER_HASH: await tokenHash(testToken),
    DB: {
      async batch(stmts) {
        const run = hook;
        hook = null;
        run?.(db);
        db.exec('BEGIN');
        try {
          const results = stmts.map(s => s.execute());
          db.exec('COMMIT');
          return results;
        } catch (e) {
          db.exec('ROLLBACK');
          throw e;
        }
      },
      prepare(sql) {
        let args = [];
        const stmt = db.prepare(sql);
        return {
          bind(...v) { args = v; return this; },
          async first() { return stmt.get(...args) || null; },
          execute() { return {results: stmt.all(...args)}; },
          async all() { return {results: stmt.all(...args)}; },
          async run() { return stmt.run(...args); },
        };
      },
    },
  };
  async function call(path, data, {id = 0, token, method} = {}) {
    const headers = {Origin: env.APP_ORIGIN};
    const auth = token === null ? null : (token ?? tokens[id]);
    if (auth) headers.Authorization = 'Bearer ' + auth;
    const r = await worker.fetch(new Request('https://worker.example' + path, {
      method: method ?? (data === undefined ? 'GET' : 'POST'), headers,
      ...(data === undefined ? {} : {body: JSON.stringify(data)}),
    }), env, {waitUntil() {}});
    return {status: r.status, data: await r.json()};
  }
  const place = (kind, id = 1, level = 1) => db.prepare(`INSERT INTO inventory
    (id,kind,price,bought_by,at,placed_uid,level,free) VALUES(?,?,0,1,?,?,?,1)`)
    .run(id, kind, BASE, 'shop-' + id, level);
  const fund = () => db.exec("INSERT INTO wallet_ledger(player,delta,reason,day,at) VALUES(1,5000,'test','',0)");
  const post = async (action, data, id = 0) => {
    const r = await call('/farm/' + action, data, {id});
    assert.equal(r.status, 200, JSON.stringify(r.data));
    return r.data;
  };
  return {db, call, place, fund, post, beforeBatch};
}
