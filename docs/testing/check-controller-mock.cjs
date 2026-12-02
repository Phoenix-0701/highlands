// Offline logic test: load the actual controller with mocked SQL session and Nest decorators.
// Does not replace MySQL integration tests.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {createRequire} = require('node:module');
const root=path.resolve(__dirname,'../..');
const server=path.join(root,'highlands-server');
const ts=process.env.TYPESCRIPT_PATH ? require(process.env.TYPESCRIPT_PATH) : createRequire(path.join(server,'package.json'))('typescript');
const noop=()=>()=>{};
class HttpException extends Error {}
const common={BadRequestException:HttpException,ConflictException:HttpException,ServiceUnavailableException:HttpException,HttpException,Injectable:noop,Controller:noop,Body:noop,Delete:noop,Get:noop,Param:noop,Patch:noop,Post:noop,Put:noop,Query:noop};
const modules={};
function load(name){
  if(modules[name]) return modules[name];
  const source=fs.readFileSync(path.join(server,'src',name+'.ts'),'utf8');
  const {outputText,diagnostics}=ts.transpileModule(source,{fileName:name+'.ts',compilerOptions:{module:ts.ModuleKind.CommonJS,target:ts.ScriptTarget.ES2022,experimentalDecorators:true},reportDiagnostics:true});
  assert.equal(diagnostics.length,0);
  const module={exports:{}}; modules[name]=module.exports;
  new Function('require','module','exports',outputText)(n=>n==='@nestjs/common'?common:n==='mysql2/promise'?{}:n.startsWith('./')?load(n.slice(2)):require(n),module,module.exports);
  return module.exports;
}
const {HighlandsController}=load('highlands.controller');
const {DatabaseService,SqlSession}=load('database.service');
async function main(){
  const calls=[]; let existing=false, currentStatus='GIO_HANG', eligible=true, failTopping=false;
  const session={
    async query(q,p){calls.push(['query',q,p]);if(q.includes('FROM KHACH_HANG'))return [{Ma_KH:8}];if(q.includes('FROM SAN_PHAM'))return [{Loai_SP:'MON_NUOC',Trang_thai:'Đang bán'}];if(q.includes('Ma_CN=?'))return existing?[{Ma_HD:41}]:[];if(q.includes('FN_DemVoucher'))return [{n:2}];if(q.includes('Ma_HD=? AND Ma_KH=?') && p[1]!==8)return [];return [{Ma_HD:41,Trang_thai:currentStatus,Ma_VCCN:9,Ma_PT:1}];},
    async write(q,p){calls.push(['write',q,p]);if(failTopping&&q.includes('CHON_TOPPING'))throw Error('test invalid topping');return {insertId:52};},
    async call(n,p){calls.push(['call',n,p]);return [{MA_CHI_TIET:3}];},
    async callSets(n,p){calls.push(['sets',n,p]);return [[{Tong_voucher_so_huu:3,So_voucher_du_dieu_kien:eligible?1:0}],eligible?[{Ma_VCCN:9}]:[]];}
  };
  const db={async transaction(c,fn){calls.push(['transaction',c]);return fn(session);}};
  const api=new HighlandsController(db);
  const body={customer:8,product:1,size:2,form:'Đá',quantity:2,note:'test',toppings:[{id:3,quantity:2}]};
  let r=await api.add(body);assert.equal(r.Ma_HD,52);assert.equal(r.Ma_chi_tiet,3);assert.ok(calls.some(x=>x[0]==='write'&&x[1].includes('INSERT INTO HOA_DON')));assert.deepEqual(calls.find(x=>x[0]==='call').slice(1),['SP_ThemMon',[52,8,1,2,'Đá',2,'test']]);assert.deepEqual(calls.find(x=>x[0]==='write'&&x[1].includes('CHON_TOPPING'))[2],[52,3,3,2]);
  calls.length=0;existing=true;r=await api.add(body);assert.equal(r.Ma_HD,41);assert.ok(!calls.some(x=>x[0]==='write'&&x[1].includes('INSERT INTO HOA_DON')));
  await assert.rejects(()=>api.add({...body,quantity:0}));await assert.rejects(()=>api.add({...body,toppings:[{id:3,quantity:1},{id:3,quantity:2}]}));
  calls.length=0;const v=await api.vouchers('41',{customer:8});assert.equal(v.available,2);assert.equal(v.vouchers.length,1);assert.deepEqual(calls.find(x=>x[0]==='sets').slice(1),['SP_XemVoucherCoTheDung',[8,41]]);
  eligible=false;await assert.rejects(()=>api.voucher('41',{customer:8,voucher:9}));eligible=true;await api.voucher('41',{customer:8,voucher:9});
  await assert.rejects(()=>api.edit('41','3',{customer:7,quantity:2,note:'x'}));await api.edit('41','3',{customer:8,quantity:2,note:'x'});await api.remove('41','3',{customer:8});
  currentStatus='CHO_POS_XAC_NHAN';await assert.rejects(()=>api.edit('41','3',{customer:8,quantity:2}));await assert.rejects(()=>api.voucher('41',{customer:8,voucher:null}));await assert.rejects(()=>api.status('41',{customer:8,status:'GIO_HANG'}));await api.status('41',{customer:8,status:'HOAN_TAT'});
  currentStatus='HOAN_TAT';await assert.rejects(()=>api.status('41',{customer:8,status:'DA_HUY'}));
  const sets=await new SqlSession({query:async()=>[[[{a:1}],[{b:2}],{affectedRows:0}]]}).callSets('SP_XemVoucherCoTheDung',[8,41]);assert.deepEqual(sets,[[{a:1}],[{b:2}]]);
  assert.deepEqual(await new SqlSession({query:async()=>[{affectedRows:1}]}).call('SP_SuaMon',[41,8,1,2,'test']),[]);
  assert.deepEqual(await new SqlSession({query:async()=>[[[{a:1}],{affectedRows:0}]]}).call('SP_ThemMon',[]),[{a:1}]);
  const txEvents=[];
  const connection={async execute(){return [[{acquired:1}]];},async query(){txEvents.push('release-lock');return [[]];},async beginTransaction(){txEvents.push('begin');},async commit(){txEvents.push('commit');},async rollback(){txEvents.push('rollback');},release(){txEvents.push('release');}};
  const service=new DatabaseService();service.pool=()=>({getConnection:async()=>connection});
  assert.equal(await service.transaction(8,async()=>42),42);assert.deepEqual(txEvents,['begin','commit','release-lock','release']);txEvents.length=0;await assert.rejects(()=>service.transaction(8,async()=>{throw new HttpException('fail');}));assert.deepEqual(txEvents,['begin','rollback','release-lock','release']);
  console.log('PASS mock: create/reuse cart, CRUD, topping parameters, multi-result voucher, ownership/state guards, commit and rollback.');
}
main().catch(e=>{console.error(e);process.exitCode=1;});
