// Every texture and font the addon names exists, with power-of-two texture sizes.
const assert=require('assert/strict'),fs=require('fs'),path=require('path');
const files=dir=>fs.readdirSync(dir,{withFileTypes:true}).flatMap(e=>e.isDirectory()?files(path.join(dir,e.name)):[path.join(dir,e.name)]);
const addon=files('addons/ForeverCoaching');
const media=new Set(addon.filter(f=>f.includes('Media')).map(f=>path.basename(f)));
const named=new Set();
for(const file of addon.filter(f=>/\.(lua|toc)$/.test(f))){
 const text=fs.readFileSync(file,'utf8');
 for(const match of text.matchAll(/([A-Za-z0-9_-]+\.(?:tga|ttf))\b/g))named.add(match[1]);
 // Names built from a list of words or a class and tree number.
 for(const line of text.split('\n').filter(l=>l.includes('local filename=')))for(const match of line.matchAll(/(?:and|or) "([A-Z][A-Za-z]+)"/g))named.add(match[1]+'.tga');
 for(const match of text.matchAll(/file="([A-Za-z]+)",frame=/g))named.add(match[1]+'.tga');
}
for(const cls of ['DRUID','HUNTER','MAGE','PALADIN','PRIEST','ROGUE','SHAMAN','WARLOCK','WARRIOR'])for(let tree=1;tree<=3;tree++)named.add(cls+'-'+tree+'.tga');
assert(named.size>60,'The check must see the texture names');
assert.deepEqual([...named].filter(name=>!media.has(name)),[],'Named in Lua but not shipped');
for(const file of addon.filter(f=>f.endsWith('.tga'))){
 const data=fs.readFileSync(file);
 for(const size of [data.readUInt16LE(12),data.readUInt16LE(14)])assert.equal(size&(size-1),0,file+': power of two');
}
assert(!addon.some(f=>f.endsWith('.jpg')),'Preview-only artwork stays out of the addon');
console.log('PASS: '+named.size+' named textures and fonts exist; all textures are power-of-two.');
