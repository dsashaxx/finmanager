const assert=require('node:assert/strict')
eval(require('fs').readFileSync('dist/model.js','utf8')+`
assert.equal(money('-1 210,25'),-121025)
assert.throws(()=>date('31.02.2026'))
assert.equal(csv('д;с;т\\n1;2;"а;б"')[1][2],'а;б')
let x={d:'2026-10-10',c:1,t:'Продукты',a:-10000}
assert.equal(unique([x],[x,x]).length,1)
assert.equal(unique([x,x],[x,x]).length,0)
const db={ops:[x,{...x,c:0,a:-3000},{...x,a:15000}],lock:[0],rates:cats.map(()=>10),goal:4000,custom:50}
for(let i=0;i<6;i++){
 const p=plan(db,i)
 assert.equal(p.limits[0],3300)
 assert.equal(p.left+p.cost,15000)
}
assert.equal(plan(db,4).left,4000)
assert.equal(plan({...db,income:0},3).left,-10450)
`)
