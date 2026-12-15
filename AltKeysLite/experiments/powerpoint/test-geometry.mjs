import { readFileSync } from "node:fs";
import assert from "node:assert/strict";
import { planAlignment } from "./geometry.mjs";

const sample = JSON.parse(readFileSync(new URL("./native.json",import.meta.url)));
const items = Object.freeze(sample.input.map(([id,left,top,width,height]) =>
  Object.freeze({id,left,top,width,height,slide:"test",kind:"shape",rotation:0,locked:false})));
assert.equal(Object.keys(sample.expected).length,8);
const equal = (x,y) => assert.ok(Math.abs(x-y) < 0.001, x + " vs " + y);
for (const [action,expected] of Object.entries(sample.expected)) {
  for (const ordered of [items,[items[1],items[2],items[0]],[...items].reverse()]) {
    const results = planAlignment(ordered,action);
    assert.deepEqual(results.map(m=>m.id),ordered.map(o=>o.id));
    for (const [i,original] of items.entries()) {
      const move = results.find(m => m.id === original.id);
      assert.equal(Object.keys(move).length,2);
      const changed = {...original,...move};
      equal(changed.left,expected[i][0]);
      equal(changed.top,expected[i][1]);
    }
  }
}
for (const patch of [{id:"A"},{slide:"other"},{width:0},{height:-2},{left:NaN},{top:Infinity},
                     {rotation:90},{locked:true},{kind:"group"},{kind:"connector"},{kind:"unknown"}]) {
  assert.throws(()=>planAlignment([items[0],{...items[1],...patch},items[2]],"right"),RangeError);
}
assert.throws(()=>planAlignment(items.slice(0,1),"left"),RangeError);
assert.throws(()=>planAlignment(items.slice(0,2),"vertical"),RangeError);
assert.throws(()=>planAlignment(items,"send"),RangeError);
assert.throws(()=>planAlignment([items[0],{...items[1],left:items[0].left},items[2]],"horizontal"),RangeError);
assert.throws(()=>planAlignment([items[0],{...items[1],width:600},items[2]],"horizontal"),RangeError);

// Extra unequal-width cases protect against distributing object centers.
for (let count=3; count<=30; count++) {
  const shapes = Array.from({length:count}, (_,i) => ({
    ...items[i%3],id:"s"+i,left:-20+i*140+(i%3),width:6+(19*i)%89
  }));
  const moves = planAlignment(shapes,"horizontal");
  equal(moves[0].left,shapes[0].left);
  equal(moves[count-1].left,shapes[count-1].left);
  const gaps = moves.slice(1).map((m,i)=>m.left-moves[i].left-shapes[i].width);
  for (const gap of gaps) equal(gap,gaps[0]);
}
console.log("PASS geometry matches eight saved native PowerPoint results in three selection orders");
console.log("PASS unsupported inputs rejected and equal gaps from 3 to 30 shapes");
