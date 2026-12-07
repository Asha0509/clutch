// Screenshot -> phone frame PNG (transparent outside the rounded body).
const sharp=require('sharp');
(async()=>{for(const n of ['home','pay','card']){
  const W=780,H=1688,b=22,r=96;
  const shot=await sharp(`shots/${n}.png`).resize(W,H).composite([{input:Buffer.from(`<svg width="${W}" height="${H}"><rect width="${W}" height="${H}" rx="${r-b}" /></svg>`),blend:'dest-in'}]).png().toBuffer();
  const pad=90; // status bar strip
  const body=Buffer.from(`<svg width="${W+2*b}" height="${H+2*b+pad}"><rect width="${W+2*b}" height="${H+2*b+pad}" rx="${r}" fill="#0B1222"/><rect x="${b}" y="${b}" width="${W}" height="${H+pad}" rx="${r-b}" fill="#F8F7F3"/><circle cx="${(W+2*b)/2}" cy="${b+42}" r="15" fill="#0B1222"/></svg>`);
  await sharp(body).composite([{input:shot,left:b,top:b+pad}]).png({palette:true,quality:92}).toFile(`img/phone_${n}.png`);
  console.log(n,W+2*b,H+2*b+pad);
}})();
