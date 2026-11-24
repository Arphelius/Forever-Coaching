const dungeons=require('../data/forever-dungeons.json');
const normal=s=>String(s||'').toLowerCase().replace(/[^a-z0-9]/g,'');
function resolveDungeon(instance,encounter,pulls){
 const names=new Set([instance,encounter,instance+': '+encounter].map(normal));
 const matches=dungeons.filter(d=>[d.name,...d.aliases].some(n=>names.has(normal(n))));
 if(matches.length===1)return matches[0];
 if(matches.length||normal(instance)!=='stratholme'||normal(encounter)!=='stratholme'||!Array.isArray(pulls))return null;
 const living=pulls.some(pull=>pull?.kill===true&&pull.encounterID===478); // Balnazzar
 const undead=pulls.some(pull=>pull?.kill===true&&pull.encounterID===484); // Lord Aurius Rivendare
 if(living===undead)return null;
 return dungeons.find(d=>d.key===(living?'stratholme-living':'stratholme-undead'));
}
module.exports={dungeons,resolveDungeon};
