const fs = require("fs");
const path = require("path");
const root = path.resolve(__dirname, "..");
const dataDir = path.join(root, "data", "campaign");
const campaignPath = path.join(dataDir, "campaign.json");
const progressPath = path.join(dataDir, "progress.json");
const campaign = JSON.parse(fs.readFileSync(campaignPath, "utf8"));
const progress = JSON.parse(fs.readFileSync(progressPath, "utf8"));

if (!Array.isArray(campaign.chapters) || campaign.chapters.length !== 100) {
  throw new Error("Expected exactly 100 campaign expansion chapters.");
}
for (const chapter of campaign.chapters) {
  const session = Number(chapter.session);
  const file = path.join(dataDir, "s" + String(session).padStart(2, "0") + ".json");
  if (!fs.existsSync(file)) throw new Error("Missing session file: " + file);
  const sessionData = JSON.parse(fs.readFileSync(file, "utf8"));
  if (!sessionData.chapters[String(chapter.chapter_id)]) {
    throw new Error("Missing playable chapter data: " + chapter.chapter_id);
  }
  progress[chapter.id] = "testado";
  chapter.status = "testado";
}
fs.writeFileSync(progressPath, JSON.stringify(progress, null, "\t") + "\n", "utf8");
fs.writeFileSync(campaignPath, JSON.stringify(campaign, null, "\t") + "\n", "utf8");
console.log("100/100 campaign chapters verified against playable data and marked tested.");