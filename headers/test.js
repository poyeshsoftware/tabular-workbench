import test from "node:test";
import assert from "node:assert/strict";
import {planHeaders} from "./index.js";
const spec = [{name:"sku",aliases:["Article ID","Référence"]},{name:"qty",optional:true}];
test("map international headings and preserve values",()=>{
  const p = planHeaders(["\uFEFFARTICLE_id","Notes"],spec);
  assert.deepEqual(p.unused,["Notes"]);
  assert.deepEqual(p.mapRow(["001","ok"]),{sku:"001"});
  assert.deepEqual(planHeaders(["QTY","référence"],spec).mapRow(["0","é"]),{sku:"é",qty:"0"});
  assert.throws(()=>p.mapRow([]),RangeError);
});
test("fail closed on ambiguous inputs",()=>{
  for(const h of [["sku","SKU"],["sku","Article-ID"],[""],["qty"]])
    assert.throws(()=>planHeaders(h,spec));
  assert.throws(()=>planHeaders(["sku","notes"],spec,{strict:true}));
  assert.throws(()=>planHeaders(["sku"],[...spec,{name:"article id"}]));
});
test("special keys and plan metadata cannot change row mapping",()=>{
  const p=planHeaders(["__proto__"],[{name:"__proto__"}]);
  p.indices.__proto__=3;
  assert.equal(p.mapRow(["value"]).__proto__,"value");
});
