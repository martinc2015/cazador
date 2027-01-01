// Run from the project root with the freshly exported index.pck, before publishing.
import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {readPack, splitDistrict} from "../scripts/split_pck.mjs";

const raw = readFileSync(process.argv[2]);
const {first,later} = splitDistrict(raw);
const files = new Map([...readPack(first).entries,...readPack(later).entries]);
const names = ["launcher_pressure","launcher_exhaust","jet"];
for (const kind of ["road","concrete","wall","soil","prop","body","drag"]) {
  for (let i=0;i<3;i++) names.push("contact_"+kind+"_"+i);
}
for (const name of names) {
  const src = "assets/audio/"+name+".wav.import";
  const target = readFileSync(src,"utf8").match(/path="res:\/\/([^"]+)"/)[1];
  assert(files.get(src)?.data.includes(target),src);
  assert(files.get(target)?.data.equals(readFileSync(target)),target);
}
const retired = /(?:^|\/)(?:blast|ignition|lanzamiento|onda|landing|masonry|fall_\w+)\.wav/;
for (const [path,entry] of files) {
  assert(!retired.test(path),path);
  if (/\.(?:gdc?|remap|import)$/.test(path)) {
    assert(!retired.test(entry.data.toString("latin1")),path);
  }
}
console.log("Web: %d audio resources match imported samples, no retired paths", names.length);
