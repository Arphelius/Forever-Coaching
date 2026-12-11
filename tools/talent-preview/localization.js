// Translate only addon-owned text nodes. Form values, links and game names stay intact.
window.AddonI18n=(()=>{
 const languages=[['en','English'],['ro','Română'],['es','Español'],['fr','Français'],['de','Deutsch'],['pt','Português'],['it','Italiano']];
 let language='en',queued=false,selector;
 languages.push(['zhcn','简体中文'],['ru','Русский'],['da','Dansk'],['nb','Norsk bokmål'],['sv','Svenska'],['ja','日本語'],['ar','العربية']);
 const original=new WeakMap(),last=new WeakMap(),attributes=new WeakMap();
 try{const saved=localStorage.getItem('fc-language');if(languages.some(([code])=>code===saved))language=saved;}catch{}
 function text(value){
  if(typeof value!=='string')return value;
  const key=value.trim();
  if(!key)return value;
  const translated=window.AddonLocaleMessages?.[language]?.[key]??window.AddonLocaleDefaults?.[key];
  return translated===undefined?value:value.replace(key,()=>translated);
 }
 function translate(){queued=false;document.documentElement.lang=language;const walker=document.createTreeWalker(document.body,NodeFilter.SHOW_TEXT);let node;while((node=walker.nextNode())){
  if(node.parentElement?.closest('script,style,textarea,input,[data-no-translate]'))continue;
  if(last.get(node)!==node.nodeValue)original.set(node,node.nodeValue);
  const source=original.get(node);if(source===undefined)continue;const translated=text(source);last.set(node,translated);if(translated!==node.nodeValue)node.nodeValue=translated;
 }
 for(const element of document.querySelectorAll?.('[placeholder],[title],[aria-label]')||[]){
  if(element.closest('[data-no-translate]'))continue;
  let record=attributes.get(element);if(!record){record={};attributes.set(element,record);}
  for(const key of ['placeholder','title','aria-label']){const value=element.getAttribute(key);if(value===null)continue;let entry=record[key];if(!entry||entry.last!==value)entry=record[key]={source:value};const translated=text(entry.source);entry.last=translated;if(value!==translated)element.setAttribute(key,translated);}
 }
 if(selector)selector.value=language;}
 function schedule(){if(!queued){queued=true;queueMicrotask(translate);}}
 function setLanguage(code){if(!languages.some(([key])=>key===code))return false;language=code;try{localStorage.setItem('fc-language',code);}catch{}schedule();return true;}
 function init(){const label=document.createElement('label'),caption=document.createTextNode('Language');selector=document.createElement('select');selector.setAttribute('aria-label','Language');selector.dataset.noTranslate='';for(const[code,name]of languages)selector.add(new Option(name,code));selector.value=language;selector.onchange=()=>setLanguage(selector.value);label.append(caption,selector);label.className='language-control';document.querySelector('header').append(label);new MutationObserver(schedule).observe(document.body,{childList:true,subtree:true,characterData:true,attributes:true,attributeFilter:['placeholder','title','aria-label']});schedule();}
 init();return {text,setLanguage,getLanguage:()=>language,languages};
})();
