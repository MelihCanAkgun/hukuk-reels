import {test} from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import worker, {tokenHash, validSubscription, deliver, inviteBattle} from '../src/worker.js';

const tokens = ['a'.repeat(43), 'b'.repeat(43)];
async function setup() {
  const db = new DatabaseSync(':memory:');
  db.exec(readFileSync(new URL('../schema.sql', import.meta.url), 'utf8'));
  for (let i=0;i<2;i++) db.prepare('INSERT INTO players(id, token_hash, name, active) VALUES (?, ?, ?, 1)')
    .run(i+1, await tokenHash(tokens[i]), ['Melih','Arkadaş'][i]);
  const env = {APP_ORIGIN:'https://app.example', APP_URL:'https://app.example/', DB:{prepare(sql) {
    let args=[];
    const stmt = db.prepare(sql);
    return {bind(...values){args=values;return this;}, async first(){return stmt.get(...args) || null;},
      async all(){return {results:stmt.all(...args)};}, async run(){return stmt.run(...args);}};
  }}};
  async function call(path, data, id=0, origin=env.APP_ORIGIN) {
    const pending=[];
    const response = await worker.fetch(new Request('https://worker.example'+path, {
      method: data === undefined ? 'GET':'POST', headers:{Origin:origin, Authorization:'Bearer '+tokens[id]},
      ...(data === undefined ? {} : {body:JSON.stringify(data)}),
    }), env, {waitUntil(p){pending.push(p);}});
    await Promise.all(pending);
    return {status:response.status, data:await response.json()};
  }
  return {db, env, call};
}
test('only two private players; bad origin and tokens cannot read scores', async()=>{
  const {db,call}=await setup();
  assert.equal((await call('/board')).data.players.length,2);
  assert.equal((await call('/board',undefined,2)).status,401);
  assert.equal((await call('/board',undefined,0,'https://evil.example')).status,403);
  assert.throws(()=>db.prepare("INSERT INTO players(id,token_hash,name) VALUES(3,'x','x')").run());
});
test('scores never decrease; overtakes notify once, ties do not notify', async()=>{
  const {db,call}=await setup();
  await call('/score',{season:2,score:100});
  assert.equal(db.prepare('SELECT COUNT(*) n FROM notifications').get().n,1);
  await call('/score',{season:2,score:100});
  await call('/score',{season:2,score:90});
  await call('/score',{season:2,score:100},1);
  assert.equal(db.prepare('SELECT COUNT(*) n FROM notifications').get().n,1);
  await call('/score',{season:2,score:110},1);
  assert.equal(db.prepare('SELECT COUNT(*) n FROM notifications').get().n,2);
  const event=db.prepare('SELECT * FROM notifications ORDER BY id DESC LIMIT 1').get();
  assert.equal(event.player_id,1);
  assert.match(event.body,/Arkadaş senin skorunu geçti/);
  await call('/score',{season:2,score:120},1);
  assert.equal(db.prepare('SELECT COUNT(*) n FROM notifications').get().n,2);
  assert.equal((await call('/score',{season:2,score:-1})).status,400);
  assert.equal((await call('/score',{season:2,score:1.5})).status,400);
});
test('each arcade game has its own leaderboard and overtake notifications', async()=>{
  const {db,call}=await setup();
  const count=()=>db.prepare('SELECT COUNT(*) n FROM notifications').get().n;
  const board=await call('/score',{game:'flappy',score:12});
  assert.deepEqual(board.data.scores,[{id:1,game:'flappy',best:12}]);
  assert.equal(count(),1);
  // Lower and equal retries keep the best and never notify.
  await call('/score',{game:'flappy',score:5});
  await call('/score',{game:'flappy',score:12},1);
  assert.equal(count(),1);
  await call('/score',{game:'flappy',score:13},1);
  assert.equal(count(),2);
  const event=db.prepare('SELECT * FROM notifications ORDER BY id DESC LIMIT 1').get();
  assert.equal(event.player_id,1);
  assert.match(event.body,/Arkadaş, Flappy Silly Cat sıralamasında seni geçti! Yeni rekor: 13/);
  // Already leading: no repeat notification.
  await call('/score',{game:'flappy',score:20},1);
  assert.equal(count(),2);
  // Games are independent of each other and of Block Blast.
  await call('/score',{game:'tower',score:7},1);
  assert.match(db.prepare('SELECT body FROM notifications ORDER BY id DESC LIMIT 1').get().body,/Adliye Kulesi.*7 kat/);
  const {data}=await call('/board');
  assert.deepEqual(data.players.map(p=>p.best),[0,0]);
  assert.deepEqual(data.scores.filter(r=>r.game==='flappy').map(r=>[r.id,r.best]),[[2,20],[1,12]]);
  assert.deepEqual(data.scores.filter(r=>r.game==='tower').map(r=>[r.id,r.best]),[[2,7]]);
  await call('/score',{game:'block',season:2,score:30});
  assert.equal((await call('/board')).data.players.find(p=>p.id===1).best,30);
  assert.equal((await call('/score',{game:'chess',score:1})).status,400);
  assert.equal((await call('/score',{game:'subway',score:-3})).status,400);
});
test('manual message requires recipient permission and has cooldown', async()=>{
  const {db,call}=await setup();
  assert.equal((await call('/message',{message:'Oynayalım mı?'})).status,400);
  // Exercise enqueue without making an external push request.
  db.prepare("INSERT INTO subscriptions VALUES('fake',2,'{}')").run();
  assert.equal((await call('/message',{message:'Oynayalım mı?'})).status,200);
  assert.equal((await call('/message',{message:'Tekrar'})).status,429);
  assert.equal((await call('/message',{message:'x'.repeat(181)})).status,400);
});
test('admin message can carry its own title instead of the default', async()=>{
  const {db,call}=await setup();
  db.prepare("INSERT INTO subscriptions VALUES('fake',2,'{}')").run();
  const text='Vadide bir kelebek belirdi. Yakalayabilir misin birtanem 😔';
  assert.equal((await call('/message',{title:text})).status,200);
  const event=db.prepare('SELECT * FROM notifications ORDER BY id DESC LIMIT 1').get();
  assert.equal(event.player_id,2);
  assert.equal(event.title,text);
  assert.equal(event.body,'\u200B');
  db.prepare('UPDATE players SET last_message = 0').run();
  assert.equal((await call('/message',{title:'x'.repeat(121)})).status,400);
  assert.equal((await call('/message',{title:'   '})).status,400);
});
test('subscription gateways cannot be arbitrary servers',()=>{
  const s={endpoint:'https://web.push.apple.com/abc',keys:{p256dh:'A'.repeat(87),auth:'B'.repeat(22)}};
  assert.equal(validSubscription(s),true);
  assert.equal(validSubscription({...s,endpoint:'https://127.0.0.1/'}),false);
  assert.equal(validSubscription({...s,endpoint:'https://web.push.apple.com.evil.example/'}),false);
  assert.equal(validSubscription({...s,endpoint:'http://web.push.apple.com/'}),false);
});
test('expired subscriptions are deleted; transient failure remains queued',async()=>{
  const {db,env}=await setup();
  db.prepare("INSERT INTO subscriptions VALUES('expired',2,'{}')").run();
  db.prepare("INSERT INTO notifications(player_id,title,body) VALUES(2,'Test','Test')").run();
  await deliver(env,async()=>410);
  assert.equal(db.prepare('SELECT COUNT(*) n FROM subscriptions').get().n,0);
  assert.equal(db.prepare('SELECT sent FROM notifications').get().sent,1);
  db.prepare("INSERT INTO subscriptions VALUES('retry',2,'{}')").run();
  db.prepare("INSERT INTO notifications(player_id,title,body) VALUES(2,'Test2','Test2')").run();
  await deliver(env,async()=>503);
  const item=db.prepare('SELECT * FROM notifications ORDER BY id DESC LIMIT 1').get();
  assert.equal(item.sent,0);
  assert.equal(item.attempts,1);
  assert.equal(item.delivery_status,'http_503');
  let calls=0;
  await deliver(env,async()=>{calls++;return 201;});
  assert.equal(calls,0, 'active lease must not be delivered twice');
});

test('player two cannot send manual notifications or spoof admin identity', async()=>{
  const {db,call}=await setup();
  for (const payload of [{message:'Test'}, {message:'Test',id:1,me:1,admin:true}]) {
    assert.equal((await call('/message',payload,1)).status,403);
  }
  assert.equal(db.prepare('SELECT COUNT(*) n FROM notifications').get().n,0);
  assert.equal(db.prepare('SELECT last_message FROM players WHERE id=2').get().last_message,0);
  db.prepare('UPDATE players SET active=0 WHERE id=2').run();
  assert.equal((await call('/message',{message:'Test'},1)).status,403);
});

test('board reports actual recipient registrations instead of inferred permission',async()=>{
  const {db,call}=await setup();
  assert.equal((await call('/board')).data.otherRegisteredDevices,0);
  db.prepare("INSERT INTO subscriptions VALUES('recipient-device',2,'{}')").run();
  const board=(await call('/board')).data;
  assert.equal(board.otherRegisteredDevices,1);
  assert.equal(board.otherCanReceive,true);
  assert.equal((await call('/board',undefined,1)).data.otherRegisteredDevices,0);
});

 test('admin sees gateway acceptance separately from enqueue and expired devices',async()=>{
  const {db,env,call}=await setup();
  db.prepare("INSERT INTO subscriptions VALUES('device',2,'{}')").run();
  db.prepare("INSERT INTO notifications(player_id,title,body) VALUES(2,'Test','Test')").run();
  await deliver(env,async()=>201);
  const info=(await call('/board')).data.lastNotification;
  assert.equal(info.delivery_status,'accepted');
  assert.equal(info.sent,1);
  assert.equal((await call('/board',undefined,1)).data.lastNotification,null);
 });

test('test player can auth and use battle but never writes to leaderboard or DB', async()=>{
  const {db,env,call}=await setup();
  // This code is public in git history: without the secret it must be refused.
  const testToken = 'test-player-battle-mode-hukuk-reels-mqcan01';
  const refused = await worker.fetch(new Request('https://worker.example/board', {
    headers:{Origin:'https://app.example', Authorization:'Bearer '+testToken}}), env, {waitUntil(){}});
  assert.equal(refused.status, 401);
  assert.equal(refused.headers.get('x-content-type-options'), 'nosniff');
  assert.equal(refused.headers.get('x-frame-options'), 'DENY');
  env.TEST_PLAYER_HASH = await tokenHash(testToken);
  const testCall = async(path, data) => {
    const pending=[];
    const response = await worker.fetch(new Request('https://worker.example'+path, {
      method: data === undefined ? 'GET':'POST',
      headers:{Origin:'https://app.example', Authorization:'Bearer '+testToken},
      ...(data === undefined ? {} : {body:JSON.stringify(data)}),
    }), env, {waitUntil(p){pending.push(p);}});
    await Promise.all(pending);
    return {status:response.status, data:await response.json()};
  };
  // Auth works — board returns me:0, test player not in player list
  const board = await testCall('/board');
  assert.equal(board.status, 200);
  assert.equal(board.data.me, 0);
  assert.ok(!board.data.players.some(p => p.id === 0), 'test player must not appear in leaderboard');
  // Score endpoint is a no-op
  const score = await testCall('/score', {score: 999999});
  assert.equal(score.status, 200);
  assert.ok(!db.prepare('SELECT * FROM players WHERE id=0').get(), 'test player must not exist in DB');
  const best = db.prepare('SELECT best FROM players WHERE id=1').get().best;
  assert.equal(best, 0, 'real player scores must be unaffected');
  // Profile is a no-op
  assert.equal((await testCall('/profile', {name:'Hacker'})).status, 200);
  assert.ok(!db.prepare("SELECT * FROM players WHERE name='Hacker'").get());
  // Subscribe/unsubscribe are no-ops
  assert.equal((await testCall('/subscribe', {endpoint:'fake'})).status, 200);
  assert.equal(db.prepare('SELECT COUNT(*) AS n FROM subscriptions WHERE player_id=0').get().n, 0);
  assert.equal((await testCall('/unsubscribe', {endpoint:'fake'})).status, 200);
  // Message denied
  assert.equal((await testCall('/message', {message:'Test'})).status, 403);
});


test('names cannot hide or spoof text with invisible or bidi characters', async()=>{
  const {call}=await setup();
  for (const name of ['ari\u202Eesrever', 'a\u200Bb', '\u2066x', 'x\uFEFFy', 'a\u0085b']) {
    assert.equal((await call('/profile',{name})).status, 400, JSON.stringify(name));
  }
  assert.equal((await call('/profile',{name:'mqcan 😎'})).status, 200);
});

test('admin can preview a manual message on own devices only', async()=>{
  const {db,call}=await setup();
  assert.equal((await call('/message',{message:'Önizleme',self:true})).status,400);
  db.prepare("INSERT INTO subscriptions VALUES('mine',1,'{}')").run();
  assert.equal((await call('/message',{message:'Önizleme',self:true})).status,200);
  const event=db.prepare('SELECT * FROM notifications ORDER BY id DESC LIMIT 1').get();
  assert.equal(event.player_id,1);
  assert.match(event.title,/Melih sana mesaj gönderdi/);
  assert.equal((await call('/message',{message:'Önizleme',self:true},1)).status,403);
});
test('Block Blast season 2: archived, zeroed, and last season cannot return', async()=>{
  const {db,call}=await setup();
  db.prepare('UPDATE players SET best = 5000 WHERE id = 1').run();
  await call('/score',{game:'flappy',score:7});
  db.exec(readFileSync(new URL('../migrations/0009_block_season_2.sql', import.meta.url), 'utf8'));
  assert.deepEqual(db.prepare('SELECT best FROM players ORDER BY id').all().map(r=>r.best),[0,0]);
  assert.equal(db.prepare('SELECT best FROM block_season_archive WHERE season=1 AND player_id=1').get().best,5000);
  const blockBest=async()=>(await call('/board')).data.players.find(p=>p.id===1).best;
  await call('/score',{score:5000}); // an older client still holding last season's record
  await call('/score',{season:1,score:4000});
  assert.equal(await blockBest(),0);
  await call('/score',{season:2,score:40});
  assert.equal(await blockBest(),40);
  // A new record made on the old version (beats the archive) is kept.
  await call('/score',{score:5200});
  assert.equal(await blockBest(),5200);
  // Without an archived record, an old client's score counts.
  await call('/score',{score:70},1);
  assert.equal((await call('/board')).data.players.find(p=>p.id===2).best,70);
  assert.equal((await call('/board')).data.scores.find(r=>r.game==='flappy').best,7, 'other games keep their records');
});
test('1v1 room invite reaches only the other player and carries the room link', async()=>{
  const {db,env}=await setup();
  env.VAPID_PRIVATE_KEY='k';
  for (const [endpoint, id] of [['https://push.example/a',1],['https://push.example/b',2],['https://push.example/c',2]]) {
    db.prepare('INSERT INTO subscriptions(endpoint, player_id, subscription) VALUES (?, ?, ?)')
      .run(endpoint, id, JSON.stringify({endpoint, keys:{}}));
  }
  const sent=[];
  await inviteBattle(env,{id:1,name:'Melih'},'ABC234',async(sub,payload)=>{
    sent.push([sub.endpoint,payload]);
    return sub.endpoint.endsWith('/c') ? 410 : 201;
  });
  assert.deepEqual(sent.map(s=>s[0]),['https://push.example/b','https://push.example/c']);
  assert.equal(sent[0][1].url,'https://app.example/?oda=ABC234');
  assert.equal(sent[0][1].tag,'battle-invite');
  assert.match(sent[0][1].body,/Melih 1v1 odası kurdu: ABC234/);
  // Geçersiz abonelik silinir; davet eden kendi bildirimini almaz.
  assert.deepEqual(db.prepare('SELECT endpoint FROM subscriptions ORDER BY endpoint').all().map(r=>r.endpoint),
    ['https://push.example/a','https://push.example/b']);
});
