const fs=require("fs"),path=require("path"),root=path.resolve(__dirname,".."),dir=path.join(root,"data","campaign");
const campaignPath=path.join(dir,"campaign.json"),progress=JSON.parse(fs.readFileSync(path.join(dir,"progress.json"),"utf8"));
const campaign=JSON.parse(fs.readFileSync(campaignPath,"utf8"));
for(const c of campaign.chapters)c.status=progress[c.id]||"planejado";
fs.writeFileSync(campaignPath,JSON.stringify(campaign,null,"\t"),"utf8");
const states=["planejado","implementado","testado","concluido"];
for(let s=2;s<=11;s++){
 const session=campaign.sessions[String(s)];
 const chapters=campaign.chapters.filter(c=>Number(c.session)===s);
 const lines=["# "+session.title,"","**Identidade:** "+session.identity,""];
 if(s===2)lines.push("**Regra:** nenhuma evolução pode ser desbloqueada nesta sessão.","");
 for(const c of chapters){
  lines.push("","## "+c.id+" — Capítulo "+c.number+": "+c.name,"",
   "| Campo | Ficha |","|---|---|",
   "| Identificador | "+c.id+" (id numérico "+c.chapter_id+") |",
   "| Localização | "+c.location+" |",
   "| Duração estimada | 10–20 min |",
   "| Objetivo principal | "+c.objective+" |",
   "| Objetivos secundários | documentos, gravações, recursos e áreas secretas |",
   "| Jogabilidade principal | "+c.gameplay+" |",
   "| Puzzles | "+c.puzzle+" |",
   "| Inimigos / ameaças | "+c.threat+" |",
   "| Evoluções utilizadas | "+(c.evolution||"—")+" |",
   "| Condição de conclusão | mecanismo/rota liberada e saída alcançada |",
   "| Conexão com o seguinte | "+c.next+" |",
   "| **Estado** | **"+String(c.status).toUpperCase()+"** |");
 }
 fs.writeFileSync(path.join(root,"docs","campanha","sessao_"+String(s).padStart(2,"0")+".md"),lines.join("\n")+"\n","utf8");
}
const lines=["# Progresso da campanha (100 capítulos)","","Estados: **PLANEJADO** → **IMPLEMENTADO** → **TESTADO** → **CONCLUÍDO**. O teste automatizado compara os estados com os capítulos carregados pelo jogo.","","A **Sessão 1** é a história original (5 capítulos). As Sessões 2–11 formam a campanha de 100 capítulos.","","| Sessão | Capítulo | Planejado | Implementado | Testado | Concluído |","|---|---|---|---|---|---|"];
for(const c of campaign.chapters){const i=states.indexOf(c.status);lines.push("| "+c.session+" | "+c.number+" — "+c.name+" | ✔ | "+(i>=1?"✔":"—")+" | "+(i>=2?"✔":"—")+" | "+(i>=3?"✔":"—")+" |");}
const count={};for(const st of states)count[st]=campaign.chapters.filter(c=>c.status===st).length;
lines.push("","**Totais:** "+states.map(st=>st+": "+count[st]).join(" · "));
fs.writeFileSync(path.join(root,"docs","PROGRESSO_CAMPANHA.md"),lines.join("\n")+"\n","utf8");
console.log(JSON.stringify(count));