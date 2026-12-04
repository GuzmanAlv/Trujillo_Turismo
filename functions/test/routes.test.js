const test=require('node:test'),assert=require('node:assert/strict');
const {validateRoute}=require('../routes-contract');
const body={origin:{latitude:-8.11,longitude:-79.02},destination:{latitude:-8.13,longitude:-79.04},travelMode:'WALK'};
test('Maps request uses approved mode and only coordinates',()=>{const r=validateRoute({...body,key:'do-not-forward'});assert.equal(r.travelMode,'WALK');assert.equal(r.origin.location.latLng.latitude,-8.11);assert.equal(r.key,undefined);});
test('Transit supported',()=>assert.equal(validateRoute({...body,travelMode:'TRANSIT'}).travelMode,'TRANSIT'));
test('Reject invalid modes and coordinates',()=>{for(const b of [{...body,travelMode:'DRIVE'},{...body,origin:{latitude:NaN,longitude:-79}},{...body,destination:{latitude:48,longitude:2}},null])assert.throws(()=>validateRoute(b));});
