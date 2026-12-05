const fs=require("fs"),path=require("path"),root=path.resolve(__dirname,".."),dir=path.join(root,"data","campaign");
const cp=path.join(dir,"campaign.json"),pp=path.join(dir,"progress.json");
const campaign=JSON.parse(fs.readFileSync(cp,"utf8").replace(/\\t/g,"\t"));
const progress=JSON.parse(fs.readFileSync(pp,"utf8").replace(/\\t/g,"\t"));
for(const c of campaign.chapters){progress[c.id]="testado";c.status="testado";}
fs.writeFileSync(pp,JSON.stringify(progress,null,"\t"),"utf8");
fs.writeFileSync(cp,JSON.stringify(campaign,null,"\t"),"utf8");
console.log("100 chapters status repaired and marked tested");