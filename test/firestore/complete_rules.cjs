const fs = require('fs');
const {initializeTestEnvironment, assertSucceeds, assertFails} = require('@firebase/rules-unit-testing');
const {doc,setDoc,updateDoc,writeBatch,getDoc,runTransaction,serverTimestamp} = require('firebase/firestore');
(async()=>{
 const env=await initializeTestEnvironment({projectId:'demo-dalil-test',firestore:{host:'127.0.0.1',port:8085,rules:fs.readFileSync('../../firestore.rules','utf8')}});
 const owner=env.authenticatedContext('owner').firestore();
 const sender=env.authenticatedContext('sender').firestore();
 const stranger=env.authenticatedContext('stranger').firestore();
 const base={ownerId:'owner',requesterId:'sender',listingId:'one',offeredListingId:'two',status:'accepted',ownerRated:false,requesterRated:false};
 async function seed(status='accepted',partial=false){
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async c=>{
   const db=c.firestore();
   await setDoc(doc(db,'listings/one'),{ownerId:'owner',status:partial?'swapped':'available',title:'Keep title'});
   await setDoc(doc(db,'listings/two'),{ownerId:'sender',status:'available',title:'Keep offered title'});
   await setDoc(doc(db,'listings/unrelated'),{ownerId:'someone',status:'available',title:'Unrelated'});
   await setDoc(doc(db,'swap_requests/r'),{...base,status});
  });
 }
 function finish(db,{other='two',extra={},includeOther=true}={}){
  const batch=writeBatch(db);
  batch.update(doc(db,'swap_requests/r'),{status:'completed'});
  batch.update(doc(db,'listings/one'),{status:'swapped',completionRequestId:'r'});
  if(includeOther) batch.update(doc(db,'listings/'+other),{status:'swapped',completionRequestId:'r',...extra});
  return batch.commit();
 }
 let passed=0;
 async function check(name,fn){await fn();passed++;console.log('PASS '+name);}
 try {
 await seed();
 await check('owner atomically completes exact two listings',()=>assertSucceeds(finish(owner)));
 await check('idempotent same-request completion',()=>assertSucceeds(finish(owner)));
 await seed();
 await check('requester cannot mark both listings completed',()=>assertFails(finish(sender)));
 await check('stranger cannot complete swap',()=>assertFails(finish(stranger)));
 await check('owner cannot change offered listing title',()=>assertFails(finish(owner,{extra:{title:'Hacked'}})));
 await check('unrelated third-party listing cannot be changed',()=>assertFails(finish(owner,{other:'unrelated'})));
 await check('request cannot complete without both listing writes',()=>assertFails(finish(owner,{includeOther:false})));
 const r=await getDoc(doc(owner,'swap_requests/r'));
 if(r.data().status!=='accepted') throw Error('Failed batch changed request');
 await check('request listing refs immutable',()=>assertFails(updateDoc(doc(owner,'swap_requests/r'),{offeredListingId:'unrelated'})));
 await check('participant IDs immutable',()=>assertFails(updateDoc(doc(sender,'swap_requests/r'),{ownerId:'sender'})));
 await seed('pending');
 await check('pending request does not authorize cross-owner writes',()=>assertFails(finish(owner)));
 await check('sender cannot accept their own outgoing request',()=>assertFails(updateDoc(doc(sender,'swap_requests/r'),{status:'accepted'})));
 await check('owner can accept',()=>assertSucceeds(updateDoc(doc(owner,'swap_requests/r'),{status:'accepted'})));
 await check('accepted request can then complete',()=>assertSucceeds(finish(owner)));
 await check('owner cannot mark rating outside review transaction',()=>assertFails(updateDoc(doc(owner,'swap_requests/r'),{ownerRated:true})));
 await check('requester cannot mark owner rating false',()=>assertFails(updateDoc(doc(sender,'swap_requests/r'),{ownerRated:false})));
 await seed('completed',true);
 await check('legacy partial completion can be repaired',()=>assertSucceeds(finish(owner)));
 await seed();
 await check('valid pending request can be created',()=>assertSucceeds(setDoc(doc(sender,'swap_requests/new'),{...base,status:'pending'})));
 await check('cannot create an already accepted request',()=>assertFails(setDoc(doc(sender,'swap_requests/fake'),base)));
 await check('cannot offer a listing owned by someone else',()=>assertFails(setDoc(doc(sender,'swap_requests/fake2'),{...base,status:'pending',offeredListingId:'unrelated'})));
 await env.withSecurityRulesDisabled(c=>updateDoc(doc(c.firestore(),'listings/two'),{status:'swapped',completionRequestId:'different'}));
 await check('cannot reuse offered listing from another completed swap',()=>assertFails(finish(owner)));
 await seed();
 await check('real transaction with both notifications matches app operation',()=>assertSucceeds(runTransaction(owner,async tx=>{
  const r=await tx.get(doc(owner,'swap_requests/r'));
  const data=r.data();
  for(const id of [data.listingId,data.offeredListingId]) await tx.get(doc(owner,'listings/'+id));
  tx.update(doc(owner,'listings/one'),{status:'swapped',completionRequestId:'r'});
  tx.update(doc(owner,'listings/two'),{status:'swapped',completionRequestId:'r'});
  tx.update(doc(owner,'swap_requests/r'),{status:'completed'});
  for(const uid of ['owner','sender']) tx.set(doc(owner,'users/'+uid+'/notifications/completed_r'),{title:'Complete',body:'Swap completed',type:'review',relatedId:'r',read:false,createdAt:serverTimestamp()});
 })));
 await seed();
 await env.withSecurityRulesDisabled(c=>updateDoc(doc(c.firestore(),'swap_requests/r'),{offeredListingId:''}));
 await check('request without an offered listing can complete',()=>assertSucceeds(finish(owner,{includeOther:false})));
 console.log('ALL '+passed+' SECURITY TESTS PASSED');
 } finally {await env.cleanup();}
})().catch(e=>{console.error(e);process.exitCode=1;});
