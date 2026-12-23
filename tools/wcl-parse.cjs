'use strict';
// Local, read-only client. Never send addon data or OAuth credentials to a report owner.
const normalize = s => String(s || '').toLowerCase().replace(/[\s'-]/g, '');
const playerName = s => String(s || '').trim().toLowerCase();
function one(rows, message) {
  if (rows.length !== 1) throw Error(message);
  return rows[0];
}
async function lookup([code, id, name, realm, metric = 'dps'], env = process.env, request = fetch) {
  if (!/^[A-Za-z0-9]{16}$/.test(code || '') || !/^[1-9]\d{0,7}$/.test(id || '') ||
      !['dps','hps','playerspeed','bossdps'].includes(metric) || ![name,realm].every(v => normalize(v) && !/[:|\x00-\x1f]/.test(v)))
    throw Error('Usage: node tools/wcl-parse.cjs REPORT_CODE FIGHT_ID NAME REALM [dps|hps|playerspeed|bossdps]');
  if (!env.WCL_CLIENT_ID || !env.WCL_CLIENT_SECRET) throw Error('Set WCL_CLIENT_ID and WCL_CLIENT_SECRET locally.');
  async function post(url, authorization, type, body) {
    const response = await request(url, {method:'POST', redirect:'error', signal:AbortSignal.timeout(20000),
      headers:{authorization,'content-type':type}, body});
    if (!response.ok) throw Error('Warcraft Logs HTTP ' + response.status);
    return response.json();
  }
  const credentials = Buffer.from(env.WCL_CLIENT_ID + ':' + env.WCL_CLIENT_SECRET).toString('base64');
  const token = await post('https://www.warcraftlogs.com/oauth/token', 'Basic ' + credentials,
    'application/x-www-form-urlencoded', 'grant_type=client_credentials');
  if (!token.access_token) throw Error('Warcraft Logs authentication failed.');
  const query = `query($code:String!, $ids:[Int]) {
    reportData { report(code:$code) {
      startTime
      fights(fightIDs:$ids) { id encounterID difficulty startTime endTime kill }
      masterData { actors(type:"Player") { id name server } }
      rankings(fightIDs:$ids, compare:Parses, timeframe:Historical, playerMetric:${metric})
    } }
  }`;
  const result = await post('https://www.warcraftlogs.com/api/v2/client', 'Bearer ' + token.access_token,
    'application/json', JSON.stringify({query,variables:{code,ids:[Number(id)]}}));
  const report = result.data?.reportData?.report;
  if (result.errors?.length || !report) throw Error('Public report or rankings unavailable.');
  const fight = one((report.fights || []).filter(f => f.id === Number(id) && f.kill === true), 'Expected one boss kill.');
  if (![report.startTime,fight.startTime,fight.endTime,fight.difficulty,fight.encounterID].every(Number.isFinite) ||
      fight.encounterID <= 0 || fight.endTime <= fight.startTime) throw Error('Missing fight details.');
  const actors = (report.masterData?.actors || []).filter(a => playerName(a.name) === playerName(name));
  const player = one(actors.filter(a => normalize(a.server) === normalize(realm)), 'Player or realm ambiguous or missing.');
  const ranking = one((report.rankings?.data || []).filter(f => Number(f.fightID ?? f.fightId) === Number(id)),
    'No unique ranked fight.');
  const rows = Object.values(ranking.roles || {}).flatMap(role => role.characters || []);
  // Rankings use global character IDs. Actors use report-local IDs.
  const character = one(rows.filter(c => {
    const server = typeof c.server === 'string' ? c.server : c.server?.name;
    return playerName(c.name) === playerName(player.name) && !!server && normalize(server) === normalize(player.server);
  }), 'No unique player percentile.');
  const value = character.rankPercent;
  if (!/^\d+(\.\d+)?$/.test(String(value)) || Number(value) > 100) throw Error('Percentile unavailable.');
  return ['FCWCL1',code,id,fight.encounterID,fight.difficulty,Math.round((report.startTime+fight.startTime)/1000),
    Math.round((fight.endTime-fight.startTime)/1000),player.name,player.server,metric,value].join(':');
}
module.exports = lookup;
if (require.main === module) lookup(process.argv.slice(2)).then(console.log).catch(error => {
  console.error(error.message);
  process.exitCode = 1;
});
