import test from 'node:test';
import assert from 'node:assert/strict';
import { collectWindowsSecurity } from '../src/pc/security-readonly.mjs';
import { collectPcStatus } from '../src/pc/metrics.mjs';
import { demoEngine,loadEngine } from '../src/engine.mjs';

test('demo Defender status is explicitly labelled as sample data',async()=>{
  const result=await collectWindowsSecurity({mode:'demo'});
  assert.equal(result.mode,'demo');
  assert.equal(result.defender.status,'ok');
  assert.equal(result.defender.source,'제공 예제 데이터');
  assert.equal(result.defender.data.realTimeProtectionEnabled,true);
});

test('local Windows diagnostics do not pretend to work on non-Windows hosts',async()=>{
  if(process.platform==='win32')return;
  const result=await collectWindowsSecurity({mode:'local'});
  assert.equal(result.mode,'local');
  for(const part of [result.network,result.firewall,result.defender,result.events.system,result.events.application])assert.equal(part.status,'error');
});

test('demo PC metrics retain their data mode',async()=>{
  const result=await collectPcStatus({mode:'demo'});
  assert.equal(result.mode,'demo');
  assert.equal(result.metrics.cpu.source,'제공 예제 데이터');
});

test('demo fixture contains access and XDR records, never real detections or execution claims',async()=>{
  const engine=demoEngine();
  const records=await engine.readEvents();
  assert.equal(engine.evidenceMode,'demo');
  assert.equal(records.filter(r=>r.kind==='xdr').length,3);
  assert(records.every(r=>r.summary.includes('예제')&&r.supportedActions.length===0));
  assert.equal(new Set(records.map(r=>r.id)).size,records.length);
  assert.equal((await engine.decideAccess({appId:'library'})).decision,'allow');
  assert.equal((await engine.decideAccess({appId:'repository'})).decision,'deny');
  assert.equal((await engine.decideAccess({appId:'approval'})).decision,'challenge');
  assert.equal((await loadEngine()).evidenceMode,'disconnected');
});
