const $=id=>document.getElementById(id);
function element(tag,text,cls){const n=document.createElement(tag);if(text!=null)n.textContent=text;if(cls)n.className=cls;return n}
const add=(node,tag,text,cls)=>{const el=element(tag,text,cls);node.append(el);return el};
const gib=n=>typeof n==='number'?(n/1024**3).toFixed(1)+' GiB':'확인 불가';
const fmt=t=>typeof t==='string'&&Number.isFinite(Date.parse(t))?new Date(t).toLocaleString('ko-KR'):'확인 불가';
const active=v=>v===true?'활성':v===false?'비활성':'확인 불가';
const setNote=(target,text,cls='muted')=>target.replaceChildren(element('p',text,cls));
function card(title,part,render){
  const el=element('section',null,'item'+(part?.status==='ok'?'':' error'));
  add(el,'h3',title);
  if(part?.status!=='ok'){add(el,'p','확인 불가 · '+(part?.error?.message||'조회 결과 없음'));return el}
  render(el,part.data,part);
  if(part.source)add(el,'p','출처: '+part.source+' · '+fmt(part.measuredAt),'source');
  return el;
}
const meter=(el,value)=>{
  if(!Number.isFinite(value))return;
  const m=element('meter');m.min=0;m.max=100;m.value=value;m.setAttribute('aria-label','사용률');el.append(m);
};
function renderPc(data){
  const target=$('pc-result');target.replaceChildren();
  if(data?.mode!=='local'||!data.metrics)return setNote(target,'실제 측정 결과를 확인할 수 없습니다.');
  const titles={cpu:'CPU',memory:'메모리',disk:'시스템 드라이브'};
  for(const key of Object.keys(titles)){
    const p=data.metrics[key];
    target.append(card(titles[key],p,(el,_d,m)=>{
      if(key==='cpu'){add(el,'p',Number.isFinite(m.percent)?m.percent.toFixed(1)+'% 사용':'확인 불가','reading');meter(el,m.percent)}
      else if(key==='memory'){add(el,'p',gib(m.usedBytes)+' / '+gib(m.totalBytes),'reading');meter(el,m.usedPercent);add(el,'p',m.basis||'','muted')}
      else add(el,'p',m.drive+' · 여유 '+gib(m.freeBytes),'reading');
    }));
  }
}
function renderSecurity(data){
  const target=$('security-result');target.replaceChildren();
  if(data?.mode!=='local')return setNote(target,'실제 Windows 조회 결과를 확인할 수 없습니다.');
  target.append(card('네트워크',data.network,(el,d)=>{
    add(el,'p','연결된 어댑터 '+d.adapters.length+'개');
    for(const a of d.adapters)add(el,'p',a.name+' · '+a.status+' · IP '+(a.ipConfigured?'설정':'확인 불가')+' · DNS '+(a.dnsConfigured?'설정':'확인 불가')+' · 게이트웨이 '+(a.gatewayConfigured?'설정':'확인 불가'),'muted');
    add(el,'p','TCP 상태: '+(Array.isArray(d.tcpStates)?d.tcpStates.map(x=>x.state+' '+x.count).join(' · ')||'없음':'확인 불가'));
  }));
  target.append(card('Windows 방화벽',data.firewall,(el,d)=>{
    for(const f of d)add(el,'p',f.profile+': '+active(f.enabled)+' · 인바운드 '+f.defaultInbound+' · 아웃바운드 '+f.defaultOutbound);
  }));
  target.append(card('Microsoft Defender',data.defender,(el,d)=>{
    add(el,'p','바이러스 백신 '+active(d.antivirusEnabled)+' · 실시간 보호 '+active(d.realTimeProtectionEnabled));
    add(el,'p','보호 서비스 '+active(d.serviceEnabled));
    add(el,'p','보안 인텔리전스 버전: '+(d.signatureVersion||'확인 불가'));
    add(el,'p','마지막 서명 업데이트: '+fmt(d.signatureLastUpdated));
  }));
  for(const k of ['system','application'])target.append(card('Windows '+(k==='system'?'System':'Application')+' 이벤트 (최근 24시간)',data.events?.[k],(el,d)=>add(el,'p','오류 '+d.errors+'건 · 경고 '+d.warnings+'건')));
}
const running=new Set();
async function read(kind){
 const target=$(kind+'-result'),btn=$(kind+'-refresh');
 if(running.has(kind))return;
 running.add(kind);btn.disabled=true;$('all-refresh').disabled=true;target.setAttribute('aria-busy','true');setNote(target,'조회 중입니다…');
 try{
  const response=await fetch(kind==='pc'?'/api/pc/status':'/api/pc/security-status',{cache:'no-store'});
  const json=await response.json();if(!response.ok||!json.ok)throw Error('request');
  (kind==='pc'?renderPc:renderSecurity)(json.data);
 }catch{setNote(target,'조회에 실패했습니다. 잠시 후 다시 시도해 주세요.','error')}
 finally{running.delete(kind);btn.disabled=false;$('all-refresh').disabled=running.size>0;target.setAttribute('aria-busy','false')}
}
$('pc-refresh').addEventListener('click',()=>read('pc'));
$('security-refresh').addEventListener('click',()=>read('security'));
$('all-refresh').addEventListener('click',()=>Promise.all([read('pc'),read('security')]));
for(const btn of document.querySelectorAll('[data-page]'))btn.addEventListener('click',()=>{
  for(const p of document.querySelectorAll('.page'))p.hidden=p.id!==btn.dataset.page;
  for(const b of document.querySelectorAll('[data-page]')){if(b===btn)b.setAttribute('aria-current','page');else b.removeAttribute('aria-current')}
});
const apps=[
 {name:'학습 자료실',decision:'허용',className:'allow',reason:'예제 정책: 등록된 기기 및 활성 세션 조건 충족'},
 {name:'개발 저장소',decision:'차단',className:'deny',reason:'예제 정책: 기기 검증 필요'},
 {name:'확인할 업무 앱',decision:'추가 확인',className:'challenge',reason:'예제 정책: 추가 확인이 필요한 업무 앱'}
];
for(const app of apps){
 const button=element('button',null,'choice');button.setAttribute('aria-pressed','false');add(button,'strong',app.name);add(button,'small','예제 접속 요청');
 button.addEventListener('click',()=>{
  for(const b of $('app-choices').children)b.setAttribute('aria-pressed',String(b===button));
  const d=element('div',null,'detail '+app.className);add(d,'h3',app.decision+' · 데모');add(d,'p',app.name);add(d,'p',app.reason);add(d,'p','실제 접근 권한은 변경되지 않습니다.','muted');$('decision').replaceChildren(d);
 });
 $('app-choices').append(button);
}
const records=[
 {kind:'access',name:'업무 앱 접속 거부',desc:'기기 검증이 필요한 개발 저장소 접속을 차단한 예제입니다.',rule:'기기 및 세션 검증',advice:'등록된 기기 상태와 정책 조건을 확인합니다.'},
 {kind:'xdr',name:'Brute Force 의심',desc:'반복 로그인 실패가 분류된 합성 예제입니다.',rule:'반복 인증 실패 검토',advice:'계정 인증 로그와 접근 실패 현황을 검토합니다.'},
 {kind:'xdr',name:'Web Injection 의심',desc:'웹 입력 이상을 분류한 합성 예제입니다.',rule:'입력 검증 및 요청 기록 검토',advice:'관련 요청 로그와 입력 검증 정책을 확인합니다.'},
 {kind:'xdr',name:'Known CVE 검토 필요',desc:'공개 취약점 대조 절차를 보여 주는 합성 예제입니다.',rule:'패키지 버전과 공개 취약점 대조',advice:'패키지 버전과 공급업체의 보안 안내를 확인합니다.'}
];
function listRecords(){
 const target=$('record-list');target.replaceChildren();setNote($('record-detail'),'기록을 선택해 주세요.');
 for(const r of records.filter(r=>$('record-filter').value==='all'||r.kind===$('record-filter').value)){
  const btn=element('button',null,'choice');btn.setAttribute('aria-pressed','false');add(btn,'strong',r.name);add(btn,'small',r.kind==='xdr'?'XDR · 합성 예제':'접속 · 합성 예제');
  btn.addEventListener('click',()=>{
   for(const b of target.children)b.setAttribute('aria-pressed',String(b===btn));
   const d=element('div',null,'detail');add(d,'h3',r.name);add(d,'p',r.desc);add(d,'p','규칙: '+r.rule);add(d,'p','검토 방향: '+r.advice);add(d,'p','현재 PC에서 탐지한 기록이 아니며 조치는 수행하지 않습니다.','muted');$('record-detail').replaceChildren(d);
  });
  target.append(btn);
 }
}
$('record-filter').addEventListener('change',listRecords);listRecords();
Promise.all([read('pc'),read('security')]);
