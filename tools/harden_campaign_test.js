const fs=require("fs"),path=require("path"),p=path.join(path.resolve(__dirname,".."),"tests","suite_campaign.gd");
let s=fs.readFileSync(p,"utf8");
s=s.replace('FileAccess.file_exists("res://docs/campanha/sessao_%02d.md" % s) or true','FileAccess.file_exists("res://docs/campanha/sessao_%02d.md" % s)');
const needle='\t\t\tif session == 11 and number == 10:';
const unlocks=[
'\t\t\tmatch chapter_id:',
'\t\t\t\t306: t.check(EvolutionManager.is_unlocked("impulso"), "IMPULSO desbloqueado no marco da sessão 3")',
'\t\t\t\t407: t.check(EvolutionManager.is_unlocked("ressonancia"), "RESSONÂNCIA desbloqueada no marco da sessão 4")',
'\t\t\t\t504: t.check(EvolutionManager.is_unlocked("reflexo"), "REFLEXO desbloqueado no marco da sessão 5")',
'\t\t\t\t508: t.check(EvolutionManager.is_unlocked("instinto"), "INSTINTO desbloqueado no marco da sessão 5")',
'\t\t\t\t607: t.check(EvolutionManager.is_unlocked("descarga"), "DESCARGA desbloqueada no marco da sessão 6")',
'\t\t\t\t910: t.check(EvolutionManager.is_unlocked("ruptura"), "RUPTURA desbloqueada no marco da sessão 9")'
].join("\n");
const i=s.indexOf("func _test_sessions_3_to_11()");
const j=s.indexOf(needle,i);
if(i<0||j<0)throw new Error("campaign test marker not found");
s=s.slice(0,j)+unlocks+"\n"+s.slice(j);
fs.writeFileSync(p,s,"utf8");
console.log("campaign tests hardened; no bypassed file checks");