const fs=require("fs"),path=require("path"),dir=path.join(path.resolve(__dirname,".."),"data","campaign");
const counts={recovery:0,ordersFixed:0};
for(let s=3;s<=11;s++){
 const file=path.join(dir,"s"+String(s).padStart(2,"0")+".json");
 const data=JSON.parse(fs.readFileSync(file,"utf8"));
 for(const chapter of Object.values(data.chapters)){
  const room=chapter.rooms[chapter.start_room];
  room.recovery=[[3,10]];
  counts.recovery++;
 }
 for(const puzzle of Object.values(data.puzzles)){
  if(puzzle.type!=="order")continue;
  const shown=puzzle.items.map(x=>x.id),solution=puzzle.solution;
  if(shown.join("|")===solution.join("|")){
   puzzle.items=puzzle.items.slice(1).concat(puzzle.items.slice(0,1));
   counts.ordersFixed++;
  }
 }
 fs.writeFileSync(file,JSON.stringify(data,null,"\t"),"utf8");
}
console.log(JSON.stringify(counts));