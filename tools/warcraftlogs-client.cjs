// Public-report API access. Credentials stay outside the addon and exported reviews.
const HOST='https://forever.warcraftlogs.com';
// Report links use the Forever site; OAuth and GraphQL use the documented
// central Warcraft Logs service, not the report website's subdomain.
const API_HOST='https://www.warcraftlogs.com';
const {mentor,renderFinding}=require('./peer-coaching.cjs');
function reportCode(value){
 if(/^[A-Za-z0-9]{16}$/.test(value||''))return value;
 let url;try{url=new URL(value);}catch{throw Error('Use a Forever Warcraft Logs report URL.');}
 const match=url.pathname.match(/^\/reports\/([A-Za-z0-9]{16})\/?$/);
 if(url.origin!==HOST||!match)throw Error('Use a report from '+HOST+'.');
 return match[1];
}
async function jsonRequest(url,options,fetcher=fetch){
 const response=await fetcher(url,{...options,redirect:'error',signal:AbortSignal.timeout(30000)});
 if(!response.ok){
  if(response.status===429){const error=new Error('Warcraft Logs rate limit reached. Scan stopped; existing catalog preserved. Retry after the API limit resets.');error.code='WCL_RATE_LIMIT';throw error;}
  const stage=new URL(url).pathname==='/oauth/token'?'authentication':'GraphQL API';
  throw Error(response.status===429?'Warcraft Logs rate limit reached; retry later.':
   response.status===404?`Warcraft Logs ${stage} endpoint not found (404). Check the service address; this is not an invalid-credentials verdict.`:
   `Warcraft Logs ${stage} request failed (${response.status}). Check ${stage==='authentication'?'client credentials':'report permissions and API access'}.`);
 }
 const raw=await response.text();if(raw.length>32*1024*1024)throw Error('Warcraft Logs response too large.');
 try{return JSON.parse(raw);}catch{throw Error('Warcraft Logs returned invalid JSON.');}
}
function createClient({clientId=process.env.WCL_CLIENT_ID,clientSecret=process.env.WCL_CLIENT_SECRET,accessToken=process.env.WCL_ACCESS_TOKEN,getAccessToken,api='client',fetcher=fetch,cacheDirectory,requestBudget=Infinity,onRequest=()=>{}}={}){
 if(!['client','user'].includes(api))throw Error('Unsupported Warcraft Logs connection.');
 if(requestBudget!==Infinity&&(!Number.isSafeInteger(requestBudget)||requestBudget<1))throw Error('Request budget must be a positive integer.');
 if(cacheDirectory&&(api!=='client'||getAccessToken))throw Error('Persistent cache is only supported for the public client collector.');
 const cache=cacheDirectory?require('./wcl-response-cache.cjs').responseCache(cacheDirectory,clientId||accessToken||'no-credentials'):null;
 const requestStats={cached:0,network:0};
 let token=accessToken,expires=accessToken?Infinity:0;
 async function query(query,variables={},cacheResponse=true){
  const cacheKey=JSON.stringify({api,query,variables});
  const cached=cacheResponse&&cache?.get(cacheKey);
  if(cached){requestStats.cached++;return cached;}
  if(requestStats.network>=requestBudget){const error=new Error('Request batch complete. Progress cached; existing catalog preserved. Run the same command again to resume.');error.code='WCL_REQUEST_BUDGET';throw error;}
  if(getAccessToken)token=await getAccessToken();
  if(!getAccessToken&&(!token||Date.now()>=expires)){
   if(!clientId||!clientSecret)throw Error('Set WCL_CLIENT_ID and WCL_CLIENT_SECRET, or WCL_ACCESS_TOKEN, outside the addon.');
   const auth=await jsonRequest('https://www.warcraftlogs.com/oauth/token',{method:'POST',headers:{Authorization:'Basic '+Buffer.from(clientId+':'+clientSecret).toString('base64'),'Content-Type':'application/x-www-form-urlencoded'},body:'grant_type=client_credentials'},fetcher);
   if(typeof auth.access_token!=='string')throw Error('Warcraft Logs token was not returned.');
   token=auth.access_token;expires=Date.now()+Math.max(1,Number(auth.expires_in||3600)-60)*1000;
  }
  if(typeof token!=='string'||!token)throw Error('Sign in to Warcraft Logs again.');
  requestStats.network++;onRequest(requestStats);
  const result=await jsonRequest(API_HOST+'/api/v2/'+api,{method:'POST',headers:{Authorization:'Bearer '+token,'Content-Type':'application/json'},body:JSON.stringify({query,variables})},fetcher);
  if(result.errors?.length||!result.data){
   const messages=(result.errors||[]).slice(0,3).map(e=>String(e.message||'Query unavailable').replace(/[\x00-\x1f]/g,' ').slice(0,300));
   const error=Error('Warcraft Logs API rejected this query. '+messages.join(' '));
   if(messages.some(message=>/\bno database points remaining\b/i.test(message)))error.code='WCL_RATE_LIMIT';
   if(result.errors?.length===1&&messages[0]==='You do not have permission to view this report.')error.code='WCL_REPORT_PERMISSION';
   throw error;
  }
  if(cacheResponse)cache?.set(cacheKey,result.data);
  return result.data;
 }
 const reports=new Map();
 async function report(value){const code=reportCode(value);if(reports.has(code))return reports.get(code);
  const data=await query(`query($code:String!){reportData{report(code:$code){code title startTime zone{id} masterData{gameVersion actors{id name server type subType} abilities{gameID name}} fights{id name encounterID difficulty gameZone{id name} hardModeLevel keystoneLevel keystoneAffixes startTime endTime kill inProgress friendlyPlayers friendlySpecs dungeonPulls{id name encounterID startTime endTime kill}}}}}`,{code});
  const result=data.reportData?.report;
  if(!result||result.code!==code||!Array.isArray(result.fights)||!Array.isArray(result.masterData?.actors))throw Error('Report metadata unavailable.');
  reports.set(code,result);return result;
 }
 async function events(code,fight,maxPages=100){
  let cursor=fight.startTime;const result=[];
  for(let page=0;page<maxPages;page++){
   const data=await query(`query($code:String!,$fight:Int!,$start:Float!,$end:Float!){reportData{report(code:$code){events(fightIDs:[$fight],startTime:$start,endTime:$end,dataType:All,includeResources:true,limit:10000,useAbilityIDs:true){data nextPageTimestamp}}}}`,{code:reportCode(code),fight:fight.id,start:cursor,end:fight.endTime});
   const batch=data.reportData?.report?.events;
   if(!Array.isArray(batch?.data))throw Error('Event page unavailable.');
   result.push(...batch.data);const next=batch.nextPageTimestamp;
   if(next==null)return {events:result,complete:true};
   if(!Number.isFinite(next)||next<=cursor)throw Error('Event pagination did not advance.');
   cursor=next;
  }
  return {events:result,complete:false};
 }
 async function topRanks(fight,actor,spec,metric,partition){
  const data=await query(`query($encounter:Int!,$difficulty:Int!,$class:String!,$spec:String!,$partition:Int,$metric:CharacterRankingMetricType!){worldData{encounter(id:$encounter){characterRankings(difficulty:$difficulty,className:$class,specName:$spec,partition:$partition,metric:$metric,page:1)}}}`,{encounter:fight.encounterID,difficulty:fight.difficulty,class:actor.subType,spec,partition,metric});
  const ranks=data.worldData?.encounter?.characterRankings;
  if(!Array.isArray(ranks?.rankings))throw Error('Leaderboard unavailable; no reference parses were assumed.');
  return ranks.rankings;
 }
 async function observedPlayers(code,fight,metric){
  if(!['dps','hps'].includes(metric))throw Error('Unsupported observed output metric.');
  const data=await query(`query($code:String!,$fight:Int!){reportData{report(code:$code){playerDetails(fightIDs:[$fight],includeCombatantInfo:false) table(fightIDs:[$fight],dataType:${metric==='hps'?'Healing':'DamageDone'})}}}`,{code:reportCode(code),fight:fight.id});
  const raw=data.reportData?.report,details=raw?.playerDetails?.data?.playerDetails??raw?.playerDetails?.playerDetails;
  const entries=raw?.table?.data?.entries;
  if(!details||!Array.isArray(entries))throw Error('Observed role/output tables unavailable for this report.');
  const rows=[],seenRoles=new Map();
  for(const [group,role]of [['dps','dps'],['healers','healer'],['tanks','tank']])for(const player of details[group]||[]){
   if(seenRoles.has(player.id)&&seenRoles.get(player.id)!==role)throw Error('A player has ambiguous logged roles in this segment.');
   seenRoles.set(player.id,role);
   const output=entries.find(e=>e.id===player.id);
   if(Number.isSafeInteger(player.id)&&Number.isFinite(output?.total)&&output.total>=0){
    const min=player.minItemLevel,max=player.maxItemLevel;
    const gearLevel=Number.isFinite(min)&&Number.isFinite(max)&&min>0&&max>=min?(min+max)/2:undefined;
    rows.push({id:player.id,role,total:output.total,level:Number.isSafeInteger(player.level)?player.level:null,gearLevel});
   }
  }
  return rows;
 }
 async function instanceReports(gameZoneID,page=1,{zoneID,startTime,endTime}={}){
  const data=await query('query($zone:Int,$page:Int!,$rankingZone:Int,$start:Float,$end:Float){reportData{reports(gameZoneID:$zone,zoneID:$rankingZone,startTime:$start,endTime:$end,page:$page,limit:10){data{code} has_more_pages}}}',{zone:gameZoneID??null,page,rankingZone:zoneID,start:startTime,end:endTime});
  const reports=data.reportData?.reports;
  if(!Array.isArray(reports?.data))throw Error('Public instance report discovery is unavailable.');
  return {codes:reports.data.map(r=>reportCode(r.code)),hasMore:reports.has_more_pages===true};
 }
 async function percentile(code,fight,actor,metric){
  const data=await query(`query($code:String!,$fight:Int!,$metric:ReportRankingMetricType!){reportData{report(code:$code){rankings(fightIDs:[$fight],playerMetric:$metric,compare:Parses,timeframe:Historical)}}}`,{code,fight:fight.id,metric});
  const ranks=data.reportData?.report?.rankings;
  const entry=ranks?.data?.find(row=>row.fightID===fight.id);
  const rows=Object.values(entry?.roles||{}).flatMap(role=>role.characters||[]);
  const player=rows.find(row=>row.id===actor.id);
  return typeof player?.rankPercent==='number'?player.rankPercent:null;
 }
 async function currentUser(){
  const data=await query('query{userData{currentUser{id name}}}');const user=data.userData?.currentUser;
  if(!Number.isSafeInteger(user?.id)||typeof user.name!=='string')throw Error('Warcraft Logs did not return your profile. Sign in with profile access.');
  return {id:user.id,name:user.name};
 }
 async function recentReports(userID,page=1){
  const data=await query('query($user:Int!,$page:Int!){reportData{reports(userID:$user,page:$page,limit:20){data{code title startTime endTime}}}}',{user:userID,page});
  const rows=data.reportData?.reports?.data;if(!Array.isArray(rows))throw Error('Your recent runs could not be loaded.');
  return rows.map(r=>({code:reportCode(r.code),title:String(r.title||'Uploaded run'),startTime:r.startTime,endTime:r.endTime}));
 }
 async function partitionFor(meta,fight,metric='dps'){
  const data=await query('query($code:String!,$fight:Int!,$metric:ReportRankingMetricType!){reportData{report(code:$code){rankings(fightIDs:[$fight],playerMetric:$metric,compare:Parses,timeframe:Historical)}}}',{code:meta.code,fight:fight.id,metric});
  const ranks=data.reportData?.report?.rankings,entry=ranks?.data?.find(r=>r.fightID===fight.id);
  const partition=entry?.partition??ranks?.partition;
  if(Number.isSafeInteger(partition)&&partition>0)return partition;
  // A current default is appropriate only for a recent report. Never apply
  // today's tuning period silently to an old run.
  const at=meta.startTime+fight.startTime,age=Date.now()-at;
  if(Number.isFinite(at)&&age>=0&&age<=7*86400000&&Number.isSafeInteger(meta.zone?.id)){
   const zones=await query('query($zone:Int!){worldData{zone(id:$zone){partitions{id name default}}}}',{zone:meta.zone.id});
   const partitions=zones.worldData?.zone?.partitions||[];
   const defaults=partitions.filter(p=>p.default===true&&Number.isSafeInteger(p.id)&&p.id>0);
   if(partitions.length===1&&defaults.length===1)return defaults[0].id;
  }
  throw Error('The matching rules period could not be identified for this run. Try a recent uploaded run.');
 }
 async function rateLimit(){
  const data=await query('{rateLimitData{limitPerHour pointsSpentThisHour pointsResetIn databaseLimitPerHour databasePointsSpentThisHour}}',{},false);
  if(!data.rateLimitData)throw Error('Warcraft Logs rate limit data was unavailable.');
  return data.rateLimitData;
 }
 async function zones(anchorID=3000, verifiedIDs=[3001,3002,3003]){
  const anchor=await query('query($id:Int!){worldData{zone(id:$id){expansion{id}}}}',{id:anchorID});
  const id=anchor.worldData?.zone?.expansion?.id;
  if(!Number.isSafeInteger(id))throw Error('Warcraft Logs did not identify the Forever expansion.');
  const data=await query('query($id:Int!){worldData{zones(expansion_id:$id){id name encounters{id name journalID} difficulties{id name}}}}',{id});
  if(!Array.isArray(data.worldData?.zones))throw Error('Forever zone metadata unavailable.');
  const zones=new Map(data.worldData.zones.map(zone=>[zone.id,zone]));
  // The central service can return an empty expansion list for Forever
  // while direct ranking-zone lookups still resolve.
  for(const zoneID of verifiedIDs){
   if(!Number.isSafeInteger(zoneID)||zoneID<1)throw Error('Invalid Warcraft Logs zone ID.');
   if(zones.has(zoneID))continue;
   const direct=await query('query($id:Int!){worldData{zone(id:$id){id name encounters{id name journalID} difficulties{id name}}}}',{id:zoneID});
   const zone=direct.worldData?.zone;
   if(zone?.id===zoneID)zones.set(zoneID,zone);
  }
  return [...zones.values()];
 }
 async function raidFightContext(code,fight){
  const data=await query('query($code:String!,$fight:Int!){reportData{report(code:$code){fights(fightIDs:[$fight]){id phaseTransitions{id startTime} enemyNPCs{id instanceCount}}}}}',{code:reportCode(code),fight:fight.id});
  const row=data.reportData?.report?.fights?.find(item=>item.id===fight.id);
  if(!row)return;
  const phases=row.phaseTransitions?.filter(phase=>Number.isSafeInteger(phase.id)&&phase.startTime>=fight.startTime&&phase.startTime<=fight.endTime)
   .map(phase=>({id:phase.id,at:(phase.startTime-fight.startTime)/1000}));
  const enemies=row.enemyNPCs?.filter(npc=>Number.isSafeInteger(npc.instanceCount)&&npc.instanceCount>0);
  return {phases,enemyCount:enemies?.length?enemies.reduce((count,npc)=>count+npc.instanceCount,0):undefined};
 }
 return {report,events,topRanks,percentile,currentUser,recentReports,partitionFor,observedPlayers,instanceReports,rateLimit,requestStats,zones,raidFightContext};
}
function specFor(report,fight,actor){const index=fight.friendlyPlayers?.indexOf(actor.id);return index>=0?fight.friendlySpecs?.[index]:null;}
function profile(report,fight,actor,stream){
 const abilities=new Map((report.masterData.abilities||[]).map(a=>[a.gameID,a.name]));
 const events=stream.events.filter(e=>Number.isFinite(e.timestamp)&&e.timestamp>=fight.startTime&&e.timestamp<=fight.endTime);
 const own=events.filter(e=>e.sourceID===actor.id);const casts=own.filter(e=>e.type==='cast');
 const counts=new Map();for(const e of casts){const id=e.abilityGameID;if(!Number.isSafeInteger(id))continue;const row=counts.get(id)||{id,name:abilities.get(id)||'Spell #'+id,count:0,first:(e.timestamp-fight.startTime)/1000};row.count++;counts.set(id,row);}
 const deaths=events.filter(e=>e.type==='death'&&e.targetID===actor.id);
 const timeline=events.filter(e=>(e.sourceID===actor.id||e.targetID===actor.id)&&['cast','death','interrupt','dispel','applybuff','removebuff','applydebuff','removedebuff','resurrect'].includes(e.type));
 const combatant=events.find(e=>e.type==='combatantinfo'&&e.sourceID===actor.id);
 const level=Number.isSafeInteger(combatant?.level)?combatant.level:Number.isSafeInteger(actor.level)?actor.level:null;
 return {report,fight,actor,spec:specFor(report,fight,actor),level,complete:stream.complete,duration:(fight.endTime-fight.startTime)/1000,casts,counts,deaths,timeline,events,abilities};
}
// Character names never ship in public data: every player is the placeholder.
const PLAYER='Example player';
const publicNames=report=>new Map((report?.masterData?.actors||[]).map(actor=>[actor.id,actor.type==='Player'?PLAYER:actor.name]));
function recordedCastTimeline(peer){
 const targets=publicNames(peer.report);
 return [...peer.casts].sort((a,b)=>a.timestamp-b.timestamp).map(event=>{
  const id=Number.isSafeInteger(event.abilityGameID)&&event.abilityGameID>0?event.abilityGameID:0;
  return [(event.timestamp-peer.fight.startTime)/1000,id,
   peer.abilities.get(id)||(id?'Spell #'+id:'Unknown cast'),targets.get(event.targetID)||''];
 });
}
function recordedScenario(peer,sourceURL){
 const own=peer.events.filter(e=>e.sourceID===peer.actor.id).sort((a,b)=>a.timestamp-b.timestamp);
 const action=e=>{const itemID=e.itemID??e.itemId;return {
  at:(e.timestamp-peer.fight.startTime)/1000,
  spellID:Number.isSafeInteger(e.abilityGameID)&&e.abilityGameID>0?e.abilityGameID:undefined,
  name:peer.abilities.get(e.abilityGameID)||(Number.isSafeInteger(itemID)&&itemID>0?e.itemName||'Item #'+itemID:'Spell #'+e.abilityGameID),
  ...(Number.isSafeInteger(itemID)&&itemID>0?{itemID}:{}),
 };};
 const casts=own.filter(e=>e.type==='cast'&&Number.isSafeInteger(e.abilityGameID)&&e.abilityGameID>0);
 const items=own.filter(e=>['cast','useitem'].includes(e.type)&&Number.isSafeInteger(e.itemID??e.itemId)&&(e.itemID??e.itemId)>0);
 const buffs=own.filter(e=>e.type==='applybuff'&&e.targetID===peer.actor.id&&Number.isSafeInteger(e.abilityGameID)&&e.abilityGameID>0);
 return {sourceURL,duration:peer.duration,casts:casts.slice(0,100).map(action),castCount:casts.length,
  items:items.slice(0,50).map(action),itemCount:items.length,buffs:buffs.slice(0,50).map(action),buffCount:buffs.length};
}
function compare(target,references,options={}){
 const good=[],observations=[],improve=[];
 const stamp=e=>((e.timestamp-target.fight.startTime)/1000).toFixed(1)+'s';
 good.push(`${target.casts.length} successful cast events; ${target.deaths.length} recorded deaths. ${target.fight.kill?'Boss defeated.':'Attempt ended without a kill.'}`);
 for(const type of ['interrupt','dispel']){const list=target.events.filter(e=>e.sourceID===target.actor.id&&e.type===type);if(list.length)good.push(`${list.length} recorded ${type} events.`);}
 for(const death of target.deaths.slice(0,3)){
  const hits=target.events.filter(e=>e.type==='damage'&&e.targetID===target.actor.id&&e.timestamp<=death.timestamp&&e.timestamp>=death.timestamp-10000).slice(-5);
  observations.push(`Death at ${stamp(death)}. Final recorded hits: ${hits.map(e=>`${target.abilities.get(e.abilityGameID)||'Spell #'+e.abilityGameID} at ${stamp(e)} (${Number(e.amount)||0})`).join('; ')||'unavailable'}. This does not establish blame.`);
  improve.push(`Review the 10 seconds before ${stamp(death)} for encounter damage, positioning and available help. The log alone does not prove a defensive was ready.`);
 }
 const coaching=mentor(target,references,options),compatible=coaching.peers;
 const comparison={schema:1,source:'Warcraft Logs',ready:coaching.ready,context:coaching.context,
  report:{code:target.report.code,fightID:target.fight.id,player:target.actor.name,realm:target.actor.server,started:target.report.startTime+target.fight.startTime},
  findings:coaching.findings};
 // Replay one actual qualifying player, never a synthetic rotation assembled
 // from several players' cast frequencies. Equipment alone is not item use.
 if(coaching.ready&&compatible.length){
  const peer=compatible[0],source=coaching.context.referencePlayers[0];
  comparison.scenario=recordedScenario(peer,source.url);
 }
 // Keep multiple decision areas visible rather than filling all cards with
 // frequency checks for the first few abilities in a spell list.
 function selected(kinds){const topics=new Map();return coaching.findings.filter(f=>kinds.includes(f.kind)).filter(f=>{const count=topics.get(f.topic)||0;topics.set(f.topic,count+1);return count<2;}).slice(0,6);}
 good.unshift(...selected(['good']).map(renderFinding));
 observations.unshift(...selected(['change','context','unavailable']).map(renderFinding));
 const practice=selected(['change','context','unavailable']);
 if(!practice.length)practice.push(...selected(['good']));
 improve.unshift(...practice.map(f=>`${f.title}\n${f.what}\nNext pull: ${f.next}`));
 const observed=coaching.context.referenceMode==='observed';
 if(coaching.ready)good.unshift(observed?`Highest observed matching ${target.role} output in the scanned sample; not a percentile or global ranking.`:`Peer group: ${compatible.length} independent ${target.spec} players on ${target.fight.name}, same instance, difficulty and game version; verified ${coaching.context.minPercentile}th percentile or higher.`);
 if(!observations.length)observations.push('No specific mistake established by these checks. Absence of findings does not establish flawless play.');
 if(!improve.length)improve.push('No specific rotation practice goal was established from the matching peer sample.');
 const timeline=target.timeline.slice(0,150).map(e=>`${stamp(e)} / ${e.type} / ${target.abilities.get(e.abilityGameID)|| (e.abilityGameID?'Spell #'+e.abilityGameID:target.actor.name)}`);
 return {good:good.join('\n'),observations:observations.join('\n\n'),improve:improve.slice(0,12).join('\n\n'),timeline:timeline.join('\n'),references:compatible.map(r=>`${HOST}/reports/${r.report.code}#fight=${r.fight.id}&source=${r.actor.id} / ${r.actor.name} / ${r.spec} / ${observed?'highest observed '+r.metric:r.percentile+' percentile'}`).join('\n'),mentoring:{ready:coaching.ready,context:coaching.context,findings:coaching.findings},comparison,coverage:`${target.complete?'Complete retrieved':'Partial'} event stream. ${observed?'Highest observed output in the scanned sample; no percentile ranking. Gear and talents are not compared, but still affect output. Tank threat is unavailable; tank output uses DPS.':`${compatible.length} compatible verified reference players at ${coaching.context.minPercentile}th percentile or higher.`} Same encounter, difficulty, class, spec, game version and zone; duration within 20%, dates within seven days. Known level differences excluded; level is not always exposed. Talent snapshots: ${coaching.context.talentSamples} reference players; ${coaching.context.talentMatches} match the exposed target IDs/ranks (${coaching.context.targetTalentsKnown?'target talents recorded':'target talents unavailable'}). Complete talent effects, gear, tuning/hotfix and assignment equivalence are not verified. Peer patterns are practice goals, not automatic error verdicts or a universal rotation. This sample does not establish which specs are most popular or best across all dungeons. Timeline shows ${Math.min(150,target.timeline.length)}/${target.timeline.length} selected events.`};
}
function encodeReview(target,analysis){
 const fields=['FCWCL1',target.report.code,target.fight.id,target.actor.name,target.actor.server||'',target.actor.subType?.toUpperCase(),target.spec||'Unknown',target.fight.encounterID,target.fight.name,Math.round(target.report.startTime+target.fight.startTime),Math.round(target.duration*1000),analysis.good,analysis.observations,analysis.improve,analysis.timeline,analysis.references,analysis.coverage];
 const result=fields.map(v=>encodeURIComponent(String(v??''))).join('|');if(result.length>60000)throw Error('Review too large for import.');return result;
}
module.exports={PLAYER,publicNames,HOST,reportCode,createClient,specFor,profile,recordedCastTimeline,recordedScenario,compare,encodeReview};
