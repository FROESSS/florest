const fs=require("fs"),path=require("path"),crypto=require("crypto");
const root=path.resolve(__dirname,".."),dir=path.join(root,"data","campaign");
const meta=JSON.parse(fs.readFileSync(path.join(dir,"campaign.json"),"utf8"));
const progressPath=path.join(dir,"progress.json");
const progress=JSON.parse(fs.readFileSync(progressPath,"utf8"));
const themes={3:["concreto","amb_house",.25],4:["lab","amb_lab",.16],5:["exterior","amb_house",.34],6:["concreto","amb_lab",.18],7:["concreto","amb_organic",.14],8:["quarto","amb_house",.19],9:["lab","amb_lab",.13],10:["organico","amb_organic",.15],11:["ruina","amb_organic",.12]};
const unlocks={306:"impulso",407:"ressonancia",504:"reflexo",508:"instinto",607:"descarga",910:"ruptura"};
const scenes=["voices","lab","forest","car","mirror","classroom","lab","fire","dawn","mirror"];
function digits(s,n){const b=crypto.createHash("sha256").update("florest-"+s+"-"+n).digest();return [0,1,2].map(i=>String(1+b[i]%9)).join("");}
function obj(id,kind,x,y,extra={}){return Object.assign({id,kind,tile:[x,y]},extra);}
function doc(id,title,chapter,body){return {id,title,chapter,body};}
function light(x,y,r,e,color,flicker=false){const o={tile:[x,y],radius:r,energy:e,color};if(flicker)o.flicker=true;return o;}
function has(text,words){const s=String(text||"").toLowerCase();return words.some(x=>s.includes(x));}
function typeOf(s,n,p){if(has(p,["ordenar","ordem","sequência","sequencia","reconstru","alinh","padr","cronol","identificar o quarto","reconhecer"]))return "order";if(has(p,["circuit","fusível","fusivel","energia","comporta","válvula","valvula","interrupt","restaurar","equipamento","calibrar","mecanismo"]))return "toggles";if(has(p,["frequência","frequencia","acúst","sonoro","rádio","radio","código","codigo","senha"]))return "code";return ["code","order","toggles"][(s+n)%3];}
function makePuzzle(s,n,cid,chapter,location,title,plan,code,docIds){
 const type=typeOf(s,n,plan),docs=[],objects=[];
 const titles=["Registro de entrada","Anotação de manutenção","Relatório de turno"];
 if(type==="code"){
  const bodies=["A primeira cifra do painel é "+code[0]+". Leia da entrada para o núcleo.","A segunda cifra é "+code[1]+". O técnico deixou a marca ao lado do conector central.","A última cifra é "+code[2]+". Use a ordem entrada, manutenção e relatório."];
  for(let i=0;i<3;i++){docs.push(doc(docIds[i],titles[i],chapter,("REGISTRO — "+location+"\n\n"+bodies[i])));objects.push(obj("pista_"+(i+1),"note",[6,15,25][i],[6,15,6][i],{name:titles[i],prompt:"Ler",important:true,solid:false,effects:[{doc:docIds[i]}]}));}
  return {type:"code",title:"Painel de acesso — "+title,digits:3,solution:code,prompt:"Três posições. Leia os registros de entrada, manutenção e relatório final.",clues:docIds.map(x=>"doc:"+x),cross_room:true,docs,objects};
 }
 if(type==="order"){
  const labelSets={3:["Rua","Comércio","Hospital","Subsolo"],4:["Identidade","Registro","Transferência","Origem"],5:["Trilha","Acampamento","Estação","Refúgio"],6:["Perímetro","Portão","Comunicação","Comando"],7:["Entrada","Bairro","Estação","Centro"],8:["Nome","Ficha","Experimento","Memória"],9:["Estrada","Portão","Preservação","Núcleo"],10:["Sinal","Voz","Escolha","Destino"],11:["Queda","Registro","Verdade","Saída"]};
  const ids=["entrada","arquivo","controle","nucleo"],labels=labelSets[s],labelsText=labels.join(" → ");
  const bodies=["MAPA DE SEQUÊNCIA — "+location+"\n\nPercorra nesta ordem: "+labelsText+". A seta indica o próximo estágio.","ANOTAÇÃO — "+title+"\n\nComece no setor externo e termine no núcleo interno.","FOLHA SOLTA\n\nOs quatro nomes aparecem em sequência. O último estágio foi marcado."];
  for(let i=0;i<3;i++){docs.push(doc(docIds[i],["Mapa de sequência","Anotação do operador","Registro pessoal"][i],chapter,bodies[i]));objects.push(obj("pista_"+(i+1),"note",[6,15,25][i],[6,15,6][i],{name:["Mapa de sequência","Anotação do operador","Registro pessoal"][i],prompt:"Ler",important:true,solid:false,effects:[{doc:docIds[i]}]}));}
  const shift=((s+n)%3)+1,items=ids.map((id,i)=>({id,label:labels[i]}));
  return {type:"order",title:"Sequenciador — "+title,items:items.slice(shift).concat(items.slice(0,shift)),solution:ids,prompt:"Organize as quatro etapas conforme o mapa. Comece pelo setor externo e termine no núcleo.",clues:docIds.map(x=>"doc:"+x),cross_room:true,docs,objects};
 }
 const labels=["Módulo de entrada","Módulo auxiliar","Módulo de contenção","Módulo central"],pattern=(s+n)%2===0?[1,0,1,0]:[0,1,1,0];
 const bodies=["DIAGRAMA — "+location+"\n\nMantenha LIGADOS: "+labels.filter((_,i)=>pattern[i]).join(", ")+".","MANUTENÇÃO — "+title+"\n\nMantenha DESLIGADOS: "+labels.filter((_,i)=>!pattern[i]).join(", ")+".","AVISO TÉCNICO\n\nA combinação incorreta reinicia o circuito, mas não danifica o mecanismo."];
 for(let i=0;i<3;i++){docs.push(doc(docIds[i],["Diagrama elétrico","Ordem de manutenção","Aviso de segurança"][i],chapter,bodies[i]));objects.push(obj("pista_"+(i+1),"note",[6,15,25][i],[6,15,6][i],{name:["Diagrama elétrico","Ordem de manutenção","Aviso de segurança"][i],prompt:"Ler",important:true,solid:false,effects:[{doc:docIds[i]}]}));}
 return {type:"toggles",title:"Controle de sistemas — "+title,labels,solution:pattern,prompt:"Confira o diagrama e a ordem de manutenção. Ative os módulos indicados e desligue os demais.",clues:docIds.map(x=>"doc:"+x),cross_room:true,docs,objects};
}
function makeChapter(s,n,c){
 const chapterId=s*100+n,cid="s"+s+"c"+String(n).padStart(2,"0"),roomId=cid+"_area";
 const theme=themes[s][0],ambientSound=themes[s][1],ambient=themes[s][2];
 const seed=crypto.createHash("sha256").update(cid).digest(),gaps=[6+seed[0]%10,6+seed[1]%10,6+seed[2]%10];
 const blocks=[];[10,20,30].forEach((x,i)=>{const g=gaps[i];blocks.push([x,2,1,Math.max(1,g-2)]);if(g+3<21)blocks.push([x,g+3,1,18-g]);});
 const docs=[],objects=[],puzzles={},memoryId=(n===1||(s===11&&n===10))?"memory_s"+s+"_"+(n===10?"final":"arrival"):null;
 const clueIds=[1,2,3].map(i=>cid+"_pista_"+i),solved=cid+"_resolvido";
 const plan=String(c.puzzle||"—"),hasPuzzle=!["","—","-","–"].includes(plan.trim()),code=digits(s,n),gates=[];
 if(hasPuzzle){
  const pd=makePuzzle(s,n,cid,chapterId,c.location,c.name,plan,code,clueIds);
  docs.push(...pd.docs);const pdcopy={...pd};delete pdcopy.docs;delete pdcopy.objects;puzzles["p_"+cid+"_access"]=pdcopy;objects.push(...pd.objects);gates.push(solved);
  const solvedEffects=[{text:"O mecanismo de "+String(c.location).toLowerCase()+" responde. As travas liberam o acesso seguinte."},{flag:solved}];
  if(memoryId)solvedEffects.push({memory:memoryId});if(unlocks[chapterId])solvedEffects.push({evo_unlock:unlocks[chapterId]});
  if(s===8&&n===10)solvedEffects.push({flag:"keep_elias_record"},{flag:"mem_pre_inauguracao"},{counter:"clara_trust",add:2});
  objects.push(obj("painel","terminal",35,gaps[2],{name:"Painel de liberação — "+c.name,prompt:"Resolver",important:true,effects:[{puzzle:"p_"+cid+"_access",silent_repeat:true,on_solved:solvedEffects}]}));
 }else{
  const clueTitles=["Rota marcada","Ordem de serviço","Bilhete encontrado"],bodies=["A saída passa pela marca externa. Ela permanece visível após a queda de energia.","Antes de sair, ative marcador externo, repetidor intermediário e sinalizador final.","O acesso não abre com força. Os três sinalizadores precisam estar ativos."];
  for(let i=0;i<3;i++){docs.push(doc(clueIds[i],clueTitles[i],chapterId,"REGISTRO — "+c.location+"\n\n"+bodies[i]));objects.push(obj("pista_"+(i+1),"note",[6,15,25][i],[6,gaps[0],gaps[1]][i],{name:clueTitles[i],prompt:"Ler",solid:false,important:true,effects:[{doc:clueIds[i]}]}));}
  const signalFlags=[1,2,3].map(i=>cid+"_sinal_"+i);gates.push(...signalFlags,solved);
  const positions=[[7,15,"Marcador externo"],[24,gaps[1],"Repetidor intermediário"],[34,gaps[2],"Sinalizador final"]];
  positions.forEach((p,i)=>{const effects=[{sfx:"confirm"},{flag:signalFlags[i]},{text:p[2]+" ativo."},{if:{flags:signalFlags.slice()},then:[{flag:solved},...(memoryId?[{memory:memoryId}]:[]),...(unlocks[chapterId]?[{evo_unlock:unlocks[chapterId]}]:[])]}];objects.push(obj("sinal_"+(i+1),"panel",p[0],p[1],{name:p[2],prompt:"Ativar",important:true,once:true,effects}));});
 }
 const storyId=cid+"_relato";docs.push(doc(storyId,"Relatório — "+c.name,chapterId,"FUNDAÇÃO AURORA — ARQUIVO LOCAL\n\nSetor: "+c.location+"\nRegistro: "+c.name+"\n\n"+c.gameplay+".\n"+c.objective+".\n\n“Se Elias chegou até aqui, então a contenção falhou outra vez.”"));
 objects.push(obj("relatorio","note",26,17,{name:"Relatório — "+c.name,prompt:"Ler",solid:false,effects:[{doc:storyId}]}));
 objects.push(obj("armario","locker",17,2,{name:"Armário de serviço",size:[1,2],prompt:"Esconder-se",hide:true,solid:true}));
 objects.push(obj("kit","medkit",6,18,{name:"Kit médico",prompt:"Pegar",px:[10,8],solid:false,important:true,vanish_when_done:true,effects:[{give:"kit_pequeno"}]}));
 objects.push(obj("pilhas","battery",36,18,{name:"Pilhas",prompt:"Pegar",px:[6,8],solid:false,once:true,vanish_when_done:true,effects:[{battery:35}]}));
 if(s===6)objects.push(obj("camera","radio",28,3,{name:"Câmera de vigilância",prompt:"Observar",effects:[{peek:{tile:[35,10],seconds:2.5,text:"A câmera mostra duas rotas. Uma está ocupada; a outra fica sem vigilância por alguns segundos."}}]}));
 if([3,5,7,9].includes(s)&&[2,5,8].includes(n))objects.push(obj("caixote","crate",8,17,{name:"Caixote deslocável",prompt:"Empurrar",solid:true,push:true,push_target:{tile:[9,17],flag:cid+"_atalho",toast:"O caixote libera um pequeno atalho."}}));
 const final=s===11&&n===10;let exitEffects;
 if(final)exitEffects=[{text:["O painel se abre. Quatro caminhos permanecem possíveis.","Elias entende que o último passo não é técnico. É uma escolha."]},{flag:"escape_tunnel_open"},{flag:"reactor_primed"},{flag:"control_card"},{flag:"mem_pre_inauguracao"},{flag:"keep_elias_record"},{counter:"clara_trust",add:2},{final_choice:true}];
 else if(n===10&&s<11)exitEffects=[{text:[c.name+" fica para trás.","O arquivo aponta para o setor seguinte."]},{session_end:s}];
 else exitEffects=[{chapter:chapterId+1}];
 objects.push(obj("saida",([3,5,7].includes(s)?"stairs":"labdoor"),40,gaps[2],{name:final?"Decidir o destino do Projeto":"Seguir para a próxima área",prompt:final?"Concluir":"Abrir",important:true,solid:false,flat:true,requires:{flags:gates},locked_text:"O acesso continua travado. Conclua os registros e ative o mecanismo desta área.",effects:exitEffects}));
 const threat=String(c.threat||""),enemies=[];
 if(!["","—","-","–"].includes(threat.trim())){const human=s===6||has(threat,["patrul","guarda","vigia","humano","segurança","vigilante","soldado"]);enemies.push({id:cid+"_ameaca",type:"caretaker",tile:[24,gaps[1]],patrol:[[22,gaps[1]],[28,gaps[1]],[28,Math.min(19,gaps[1]+2)],[22,Math.max(3,gaps[1]-2)]],style:human?"vigia":"figura",vision:s<=5?.68:(s>=9?.82:.74),patrol_speed:s<6?38:44,chase_speed:s<6?78:(s<9?88:94)});}
 const zones=[];if([5,7,9].includes(s)&&[3,7].includes(n))zones.push({rect:[21,5,5,4],kind:"smoke",clears_if:{flags:[solved]}});
 const room={name:c.location,size:[42,22],theme,ambient,ambient_sound:ambientSound,spawns:{entrada:[3,10]},objects,blocks,lights:[light(6,6,84,.38,"#d7d8c8",[4,6,9].includes(s)),light(16,gaps[0],82,.42,"#a8c8d0",[3,7].includes(s)),light(25,gaps[1],86,.43,"#d0a070",[5,10].includes(s)),light(36,gaps[2],74,.38,"#e0d0a0")],enemies,recovery:[[3,10]],zones_fx:zones,overgrowth:theme==="organico"?.18:0,clutter:.035,no_clara:true};
 const chapter={title:c.name,subtitle:c.location+".",start_room:roomId,start_spawn:"entrada",objective:c.objective,intro_lines:[c.name+". "+c.location+".",String(c.gameplay),"Elias precisa "+String(c.objective).replace(/^./,x=>x.toLowerCase())+"."],end_lines:[c.name+" fica para trás. O registro foi preservado.","A rota aponta para o próximo setor."],rooms:{[roomId]:room}};
 if(final)chapter.end_lines=["O Projeto não termina no núcleo. Termina no que Elias decide fazer com ele."];
 const memories={};if(memoryId)memories[memoryId]={title:final?"A memória original":"Memória — sessão "+s,scene:scenes[s-3],lines:["Uma lembrança atravessa o ruído de "+String(c.location).toLowerCase()+".","Alguém repete o nome “"+c.name+"” como se fosse uma senha.","Elias percebe que o que perdeu ainda está tentando voltar."]};
 return {chapter,docs,puzzles,memories};
}
const counts={};
for(let s=3;s<=11;s++){
 const chapters={},docs={},puzzles={},memories={},list=meta.chapters.filter(c=>Number(c.session)===s);
 for(const c of list){const built=makeChapter(s,Number(c.number),c);chapters[String(c.chapter_id)]=built.chapter;for(const d of built.docs)docs[d.id]=Object.fromEntries(Object.entries(d).filter(([k])=>k!=="id"));Object.assign(puzzles,built.puzzles);Object.assign(memories,built.memories);progress[c.id]="implementado";}
 const cutscenes={};if(s<11)cutscenes["session_end_"+s]={title:"FIM DA SESSÃO "+s+" — "+meta.sessions[String(s)].title.split("—").pop().trim().toUpperCase(),subtitle:"A rota seguinte foi localizada.",scene:"title_"+((s%5)+1),sound:"chapter",lines:["Elias concluiu "+meta.sessions[String(s)].title.split("—").pop().trim()+".","O arquivo recuperado aponta para o próximo setor. A jornada continua."]};
 fs.writeFileSync(path.join(dir,"s"+String(s).padStart(2,"0")+".json"),JSON.stringify({chapters,docs,puzzles,memories,cutscenes},null,"\t"),"utf8");
 counts[s]={chapters:Object.keys(chapters).length,rooms:Object.values(chapters).reduce((a,c)=>a+Object.keys(c.rooms).length,0),docs:Object.keys(docs).length,puzzles:Object.keys(puzzles).length,memories:Object.keys(memories).length};
}
fs.writeFileSync(progressPath,JSON.stringify(progress,null,"\t"),"utf8");
const s02path=path.join(dir,"s02.json"),s02=JSON.parse(fs.readFileSync(s02path,"utf8"));s02.cutscenes=s02.cutscenes||{};s02.cutscenes.session_end_2={title:"FIM DA SESSÃO 2 — CINZAS DE UM PASSADO",subtitle:"A cidade deixou de ser apenas uma promessa.",scene:"title_2",sound:"chapter",lines:["Elias atravessa o limite da cidade.","Há pessoas por trás das janelas. E alguém já sabe que ele chegou."]};fs.writeFileSync(s02path,JSON.stringify(s02,null,"\t"),"utf8");
console.log(JSON.stringify(counts,null,2));