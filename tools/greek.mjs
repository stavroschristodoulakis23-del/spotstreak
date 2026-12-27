import * as A from 'acorn';import {readFileSync as r} from 'fs';
// Lists every English line of app.js that has no Greek in el.js yet. Needs: npm i acorn. Run from the project's folder: node tools/greek.mjs
const s=r('app.js','utf8');const ast=A.parse(s,{ecmaVersion:'latest',locations:true});
const out=[];const seen=new Set();
const add=(t,l)=>{t=t.replace(/&nbsp;/g,' ').replace(/\s+/g,' ').trim();if(!t||!/[A-Za-z]{2}/.test(t.replace(/⟦[^⟧]*⟧/g,''))||/[α-ωά-ώ]/i.test(t.replace(/⟦[^⟧]*⟧/g,'')))return;if(seen.has(t))return;seen.add(t);out.push([l,t])};
const html=(h,l)=>{ // text segments + attributes
  for(const m of h.matchAll(/(aria-label|placeholder|title|alt)="([^"]*)"/g))add('@'+m[2],l);
  h.replace(/<svg[\s\S]*?<\/svg>/g,'<>').replace(/<style[\s\S]*?<\/style>/g,'<>').split(/<[^>]*>/).forEach(t=>add(t,l))};
const short=n=>{const c=s.slice(n.start,n.end);return c.length>60?c.slice(0,57)+'…':c};
const looks=t=>/^[A-Z][a-z’']+( |$|[.?!,])/.test(t)||/ [a-z’']+ /.test(t)||/^[a-z]+ [a-z]+/.test(t)||/^ /.test(t)&&/[a-z]/.test(t);
const walk=(n,p)=>{if(!n||typeof n!=='object')return;if(Array.isArray(n))return n.forEach(x=>walk(x,p));
 if(n.type==='TemplateLiteral'){let h='';n.quasis.forEach((q,i)=>{h+=q.value.cooked;if(n.expressions[i])h+='⟦'+short(n.expressions[i]).replace(/[<>"]/g,'')+'⟧'});if(/</.test(h)||looks(h)||/⟧ [a-z]/.test(h))html(h,n.loc.start.line);n.expressions.forEach(x=>walk(x,n));return}
 if(n.type==='Literal'&&typeof n.value==='string'){const v=n.value;if(/</.test(v))html(v,n.loc.start.line);else if(looks(v)&&!/^[a-z-]+:|px|\bvar\(|=/.test(v))add(v,n.loc.start.line)}
 for(const k in n)if(k!=='loc'&&n[k]&&typeof n[k]==='object')walk(n[k],n)};
walk(ast);const t=eval(r('el.js','utf8')+';EL_TR');console.log(out.filter(x=>!/⟦/.test(x[1])&&!t.has(x[1].replace(/^@/,''))).map(x=>x.join('\t')).join('\n'));
