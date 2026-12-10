// Exercises the actual browser implementation without a phone or third-party packages.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict');
const src=fs.readFileSync(path.join(__dirname,'../Web/imSignet.js'),'utf8');
const defs=src.slice(src.indexOf('const utf06='),src.indexOf('function label06('))+src.slice(src.indexOf('function targets07('),src.indexOf('async function draw07('));
const ctx=vm.createContext({Blob,TextEncoder,TextDecoder,Uint8Array,DataView,DecompressionStream,Map,Error});
const {readIPA06,targets07,pack07,entry07,dims07}=vm.runInContext(defs+'\n;({readIPA06,targets07,pack07,entry07,dims07})',ctx);
(async()=>{const file=new Blob([fs.readFileSync(path.join(__dirname,'Orbit-Demo.ipa'))]);const m=await readIPA06(file);assert.equal(m.info.CFBundleDisplayName,'Орбита');const icons=targets07(m);assert.equal(icons.length,2);
const replacements=new Map();for(const e of icons){const b=await entry07(m,e),wh=dims07(b)[0];assert.ok([120,180].includes(wh));replacements.set(e.name,new Uint8Array(fs.readFileSync(path.join(__dirname,`replacement-${wh}.png`))));}
const out=pack07(m,{CFBundleIdentifier:'org.example.edited',CFBundleDisplayName:'Тест'},replacements);const again=await readIPA06(out);assert.equal(again.info.CFBundleDisplayName,'Тест');assert.equal(again.info.CFBundleIdentifier,'org.example.edited');for(const e of targets07(again))assert.deepEqual(await entry07(again,e),replacements.get(e.name));assert.equal((await readIPA06(file)).info.CFBundleDisplayName,'Орбита');await assert.rejects(()=>readIPA06(new Blob(['bad'])));console.log('PASS: read, metadata and icon edits, export and reimport, unchanged original, invalid file.');})().catch(e=>{console.error(e);process.exitCode=1});
