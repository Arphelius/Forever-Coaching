function toLua(value){
 if(value==null)return 'nil';
 if(typeof value==='string')return '"'+value.replace(/[\\"\x00-\x1f\x7f]/g,c=>c==='\\'?'\\\\':c==='"'?'\\"':'\\'+c.charCodeAt(0).toString().padStart(3,'0'))+'"';
 if(typeof value==='number'){if(!Number.isFinite(value))throw Error('Invalid numeric log value.');return String(value);}
 if(typeof value==='boolean')return String(value);
 if(Array.isArray(value))return '{'+value.map(toLua).join(',')+'}';
 if(typeof value==='object')return '{'+Object.entries(value).map(([key,item])=>'['+toLua(key)+']='+toLua(item)).join(',')+'}';
 throw Error('Unsupported log data.');
}
// The public catalog is large: write key= where Lua allows it instead of ["key"]=.
// Both directions skip over strings, so text inside them is never touched.
const KEYWORDS=new Set('and break do else elseif end false for function if in local nil not or repeat return then true until while'.split(' '));
const shortKeys=text=>text.replace(/\["([A-Za-z_]\w*)"\]=|"(?:[^"\\]|\\.)*"/g,(match,key)=>key&&!KEYWORDS.has(key)?key+'=':match);
const quoteKeys=text=>text.replace(/("(?:[^"\\]|\\.)*")|([{,])([A-Za-z_]\w*)=/g,(match,string,open,key)=>string||open+'["'+key+'"]=');
module.exports={toLua,shortKeys,quoteKeys};
