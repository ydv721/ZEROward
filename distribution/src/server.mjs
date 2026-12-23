import {createServer} from 'node:http';
import {readFile} from 'node:fs/promises';
import {resolve,dirname} from 'node:path';
import {fileURLToPath} from 'node:url';
import {collectPcStatus} from './pc/metrics.mjs';
import {collectWindowsSecurity} from './pc/security-readonly.mjs';

const port=Number(process.env.ZERO_PORT||5190);
if(!Number.isInteger(port)||port<1024||port>65535)throw Error('Invalid ZERO_PORT');
const publicRoot=resolve(dirname(fileURLToPath(import.meta.url)),'../public');
const routes=new Map([['/',['index.html','text/html; charset=utf-8']],['/app.js',['app.js','text/javascript; charset=utf-8']],['/style.css',['style.css','text/css; charset=utf-8']]]);
const origin='http://127.0.0.1:'+port;
const headers={
  'Cache-Control':'no-store',
  'X-Content-Type-Options':'nosniff',
  'Referrer-Policy':'no-referrer',
  'Content-Security-Policy':"default-src 'none'; script-src 'self'; style-src 'self'; connect-src 'self'; img-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'"
};
const send=(res,status,data,type='application/json; charset=utf-8')=>{
  if(res.destroyed||res.writableEnded)return;
  res.writeHead(status,{...headers,'Content-Type':type});
  res.end(type.startsWith('application/json')?JSON.stringify(data):data);
};
const server=createServer(async(req,res)=>{
  // Only a loopback client with the exact local Host may request PC information.
  // Cross-origin browser requests and DNS-rebinding hosts are rejected.
  if(req.headers.host!=='127.0.0.1:'+port||req.headers.origin&&req.headers.origin!==origin||
    req.headers['sec-fetch-site']==='cross-site'){
    return send(res,403,{ok:false,error:'LOCAL_REQUEST_ONLY'});
  }
  if(req.method!=='GET')return send(res,405,{ok:false,error:'METHOD_NOT_ALLOWED'});
  const path=req.url;
  if(routes.has(path)){
    try{const [name,type]=routes.get(path);send(res,200,await readFile(resolve(publicRoot,name)),type);}
    catch{send(res,404,{ok:false,error:'FILE_NOT_FOUND'});}
    return;
  }
  if(path==='/api/health')return send(res,200,{ok:true,edition:'ZEROward Local',mode:'local'});
  if(path!=='/api/pc/status'&&path!=='/api/pc/security-status')return send(res,404,{ok:false,error:'NOT_FOUND'});
  const controller=new AbortController();
  const cancel=()=>controller.abort();
  res.once('close',cancel);
  const timer=setTimeout(cancel,14000);
  try {
    const data=path==='/api/pc/status'
      ? await collectPcStatus({mode:'local',signal:controller.signal})
      : await collectWindowsSecurity({mode:'local',signal:controller.signal});
    send(res,200,{ok:true,data});
  }catch{send(res,503,{ok:false,error:'진단 정보를 확인할 수 없습니다. 다시 조회해 주세요.'});}
  finally{clearTimeout(timer);res.removeListener('close',cancel);}
});
server.requestTimeout=15000;
server.headersTimeout=10000;
server.listen(port,'127.0.0.1',()=>console.log('ZEROward Local: '+origin));
