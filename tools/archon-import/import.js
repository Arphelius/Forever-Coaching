const byId=id=>document.getElementById(id);
const lookup=byId('lookup'),form=byId('prepare'),fight=byId('fight'),player=byId('player');
const result=byId('result'),code=byId('code'),status=byId('status');
let report,fights=[];
function options(select,rows,label){
 select.replaceChildren(...rows.map(row=>new Option(label(row),String(row.id))));
}
function players(){
 options(player,fights.find(row=>row.id===Number(fight.value)).players,row=>row.name+(row.server?' · '+row.server:''));
}
async function request(endpoint,body,button){
 button.disabled=true;status.textContent='Fetching Warcraft Logs data…';result.hidden=true;
 try{
  const response=await fetch(endpoint,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)});
  const data=await response.json();
  if(!response.ok)throw Error(data.error);
  status.textContent='';
  return data;
 }catch(error){status.textContent=error.message;}
 finally{button.disabled=false;}
}
lookup.addEventListener('submit',async event=>{
 event.preventDefault();form.hidden=true;
 const link=byId('report').value.trim();
 const data=await request('/inspect',{report:link},lookup.querySelector('button'));
 if(!data)return;
 report=link;fights=data.fights;
 if(!fights.length){status.textContent='No completed supported dungeon runs or raid encounters were found.';return;}
 options(fight,fights,row=>row.name+' · Fight '+row.id);players();form.hidden=false;
});
fight.addEventListener('change',players);
form.addEventListener('submit',async event=>{
 event.preventDefault();
 const data=await request('/prepare',{report,fight:Number(fight.value),player:Number(player.value)},form.querySelector('button'));
 if(data){code.value=data.code;result.hidden=false;code.select();}
});
byId('copy').addEventListener('click',async()=>{
 try{await navigator.clipboard.writeText(code.value);status.textContent='Review code copied.';}
 catch{code.focus();code.select();status.textContent='Press Ctrl+C to copy the selected code.';}
});
