// Mermaid: Trusted Types + SVG scrub, no innerHTML.
(() => {
const d=document,m=window.mermaid,me=d.currentScript,r=d.documentElement;
if(!m||!me)return;
const mq=matchMedia("(prefers-color-scheme:dark)"),s=matchMedia("(prefers-reduced-motion:reduce)").matches;
const it=[...d.querySelectorAll(".mt-main code.language-mermaid")].map((c)=>({b:c.closest("div.highlighter-rouge")||c.closest("pre")||c,s:c.textContent}));
if(!it.length)return;
const B="script|iframe|object|embed|foreignObject",br=new RegExp("^("+B+")$","i"),kr=new RegExp("<("+B+")[\\s\\S]*?<\\/\\1>","gi");
const k=(x)=>x.replace(kr,"");
let p,t0,n=0;
const draw=()=>{
const dt=me.dataset.mtTheme,t=dt&&dt!="auto"?dt:(r.dataset.theme?r.dataset.theme=="dark":mq.matches)?"dark":"default";
if(t==t0)return;
t0=t;
m.initialize({startOnLoad:false,securityLevel:"strict",theme:t,themeCSS:s?"*{animation:none!important;transition:none!important}":""});
it.forEach((i)=>m.render("mt-mermaid-"+n++,i.s).then(({svg})=>{
const tt=window.trustedTypes;
if(!p&&tt?.createPolicy)try{p=tt.createPolicy("modootoday-mermaid",{createHTML:k});}catch{}
const e=new DOMParser().parseFromString(p?p.createHTML(svg):k(svg),"image/svg+xml")?.documentElement;
if(!e||e.localName!="svg"||e.querySelector("parsererror"))return;
for(const x of [e,...e.querySelectorAll("*")]){
if(br.test(x.localName)){x.remove();continue;}
for(const a of [...x.attributes])if(/^on/i.test(a.name)||(/href$/i.test(a.name)&&/^(?:java|vb)script:|data:/i.test(a.value.replace(/[\s\x00-\x1f]+/g,""))))x.removeAttribute(a.name);
}
let f=i.f;
if(!f){f=i.f=d.createElement("div");f.className="mt-mermaid";f.style.overflowX="auto";i.b.before(f);i.b.hidden=true;}
f.replaceChildren(d.importNode(e,true));
if(f.scrollWidth>f.clientWidth+1){f.tabIndex=0;f.role="region";f.ariaLabel=r.dataset.mtDiagram||"Diagram";}
},()=>{}));
};
draw();
new MutationObserver(draw).observe(r,{attributes:true,attributeFilter:["data-theme"]});
mq.addEventListener?.("change",draw);
})();
