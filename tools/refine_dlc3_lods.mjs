// Reuse the installed Meshoptimizer, retaining facial/hand detail in the near LOD.
import fs from 'node:fs';
import {createRequire} from 'node:module';
const [filename, dependencyRoot] = process.argv.slice(2);
const {MeshoptSimplifier: s} = createRequire(dependencyRoot + '/package.json')('meshoptimizer');
await s.ready;
const file = fs.readFileSync(filename);
const jsonLength = file.readUInt32LE(12);
const doc = JSON.parse(file.subarray(20, 20 + jsonLength).toString());
let bin = file.subarray(28 + jsonLength);
function read(index, Type, width) {
    const a = doc.accessors[index], v = doc.bufferViews[a.bufferView];
    return new Type(bin.buffer, bin.byteOffset + (v.byteOffset || 0) + (a.byteOffset || 0), a.count * width);
}
const near = doc.meshes[0].primitives[0], attrs = near.attributes;
const positions = read(attrs.POSITION, Float32Array, 3);
const uv = read(attrs.TEXCOORD_0, Float32Array, 2);
const normals = read(attrs.NORMAL, Float32Array, 3);
const joints = read(attrs.JOINTS_0, Uint16Array, 4);
const weights = read(attrs.WEIGHTS_0, Float32Array, 4);
const idx = read(near.indices, Uint32Array, 1);
const detail = new Float32Array(positions.length / 3 * 5);
const locks = new Uint8Array(positions.length / 3);
for (let i=0;i<locks.length;i++) {
    detail.set([uv[i*2],uv[i*2+1],normals[i*3],normals[i*3+1],normals[i*3+2]],i*5);
    if (positions[i*3+1] > 1.48) locks[i] = 1;
    for (let k=0;k<4;k++) if ((joints[i*4+k]===8 || joints[i*4+k]===14) && weights[i*4+k]>.35) locks[i]=1;
}
for (let level=0;level<3;level++) {
    const target = [21000,5200,980][level];
    const [out, error] = s.simplifyWithAttributes(idx,positions,3,detail,5,[.08,.08,.025,.025,.025],level===0?locks:null,target*3,level===0?.003:1,level===0?['LockBorder','Prune']:['Permissive','Prune']);
    const padding = Buffer.alloc((-bin.length)&3);
    const data = Buffer.from(out.buffer,out.byteOffset,out.byteLength);
    const view = doc.bufferViews.length;
    doc.bufferViews.push({buffer:0,byteOffset:bin.length+padding.length,byteLength:data.length});
    doc.meshes[level].primitives[0].indices = doc.accessors.length;
    doc.accessors.push({bufferView:view,componentType:5125,count:out.length,type:'SCALAR'});
    bin = Buffer.concat([bin,padding,data]);
    console.log(`LOD ${level}: ${out.length/3} triangles; relative error ${error}`);
}
doc.buffers[0].byteLength = bin.length;
let json = Buffer.from(JSON.stringify(doc));
json = Buffer.concat([json,Buffer.alloc((-json.length)&3,32)]);
bin = Buffer.concat([bin,Buffer.alloc((-bin.length)&3)]);
const header = Buffer.alloc(20), binaryHeader = Buffer.alloc(8);
header.writeUInt32LE(0x46546c67,0); header.writeUInt32LE(2,4); header.writeUInt32LE(28+json.length+bin.length,8);
header.writeUInt32LE(json.length,12); header.writeUInt32LE(0x4e4f534a,16);
binaryHeader.writeUInt32LE(bin.length,0); binaryHeader.writeUInt32LE(0x004e4942,4);
fs.writeFileSync(filename,Buffer.concat([header,json,binaryHeader,bin]));
