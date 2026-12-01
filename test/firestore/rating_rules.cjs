const fs=require('fs');
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const {doc,setDoc,updateDoc,writeBatch,getDoc,serverTimestamp,runTransaction}=require('firebase/firestore');
(async()=>{
 const env=await initializeTestEnvironment({projectId:'demo-dalil-test',firestore:{host:'127.0.0.1',port:8085,rules:fs.readFileSync('../../firestore.rules','utf8')}});
 const owner=env.authenticatedContext('owner').firestore(), sender=env.authenticatedContext('sender').firestore(), stranger=env.authenticatedContext('stranger').firestore();
 const base={ownerId:'owner',requesterId:'sender',listingId:'one',offeredListingId:'two',status:'completed',ownerRated:false,requesterRated:false};
 async function seed(status='completed'){
  await env.clearFirestore();await env.withSecurityRulesDisabled(async c=>{
   const db=c.firestore();
   await setDoc(doc(db,'users/owner'),{name:'Owner',ratingCount:0,ratingAvg:0});
   await setDoc(doc(db,'users/sender'),{name:'Sender',ratingCount:2,ratingAvg:3.5});
   await setDoc(doc(db,'users/stranger'),{name:'Stranger',ratingCount:0,ratingAvg:0});
   await setDoc(doc(db,'swap_requests/r'),{...base,status});
  });
 }
 async function rate(db,author='owner',opts={}){
  const target=opts.target??(author==='owner'?'sender':'owner');
  const id=opts.id??'r_'+author;
  const snapshot=await getDoc(doc(db,'users/'+target));const old=snapshot.data();
  const count=old.ratingCount??0,avg=old.ratingAvg??0,rating=opts.rating??5;
  const b=writeBatch(db);
  b.set(doc(db,'reviews/'+id),{authorId:author,targetUserId:target,requestId:'r',authorName:'Author',rating,comment:'Fine',createdAt:serverTimestamp(),...(opts.reviewExtra??{})});
  if(!opts.noAggregate)b.update(doc(db,'users/'+target),{ratingCount:count+1,ratingAvg:(avg*count+rating)/(count+1),lastReviewId:id,...(opts.userExtra??{})});
  if(!opts.noFlag)b.update(doc(db,'swap_requests/r'),{[author==='owner'?'ownerRated':'requesterRated']:true});
  return b.commit();
 }
 let passed=0;async function check(name,fn){await fn();console.log('PASS '+name);passed++;}
 try{
 await seed();await check('owner rates requester with correct aggregate',()=>assertSucceeds(rate(owner)));
 await check('requester can rate owner independently',()=>assertSucceeds(rate(sender,'sender')));
 await check('duplicate same-side review rejected',()=>assertFails(rate(owner)));
 await check('review cannot be edited',()=>assertFails(updateDoc(doc(owner,'reviews/r_owner'),{rating:1})));
 await seed();
 await check('stranger cannot rate participants',()=>assertFails(rate(stranger,'stranger',{target:'owner'})));
 await check('rating cannot target unrelated user',()=>assertFails(rate(owner,'owner',{target:'stranger'})));
 await check('self rating denied',()=>assertFails(rate(owner,'owner',{target:'owner'})));
 await check('zero stars denied',()=>assertFails(rate(owner,'owner',{rating:0})));
 await check('six stars denied',()=>assertFails(rate(owner,'owner',{rating:6})));
 await check('fractional stars denied',()=>assertFails(rate(owner,'owner',{rating:4.5})));
 await check('random review ID denied',()=>assertFails(rate(owner,'owner',{id:'random'})));
 await check('missing aggregate denied',()=>assertFails(rate(owner,'owner',{noAggregate:true})));
 await check('missing rated flag denied',()=>assertFails(rate(owner,'owner',{noFlag:true})));
 await check('forged average denied',()=>assertFails(rate(owner,'owner',{userExtra:{ratingAvg:5}})));
 await check('forged count denied',()=>assertFails(rate(owner,'owner',{userExtra:{ratingCount:100}})));
 await check('target profile name cannot be changed with rating',()=>assertFails(rate(owner,'owner',{userExtra:{name:'Hacked'}})));
 await check('own aggregate cannot be edited directly',()=>assertFails(updateDoc(doc(owner,'users/owner'),{ratingAvg:5,ratingCount:100})));
 await check('rated flag cannot be saved alone',()=>assertFails(updateDoc(doc(owner,'swap_requests/r'),{ownerRated:true})));
 await check('own profile editing still works',()=>assertSucceeds(updateDoc(doc(owner,'users/owner'),{name:'New name',phone:'010'})));
 await seed('accepted');await check('accepted but incomplete request cannot be rated',()=>assertFails(rate(owner)));
 await seed();
 await check('real rating transaction succeeds',()=>assertSucceeds(runTransaction(owner,async tx=>{
  await tx.get(doc(owner,'swap_requests/r'));await tx.get(doc(owner,'reviews/r_owner'));const profile=await tx.get(doc(owner,'users/sender'));const d=profile.data();
  tx.set(doc(owner,'reviews/r_owner'),{authorId:'owner',targetUserId:'sender',requestId:'r',authorName:'Owner',rating:4,comment:'OK',createdAt:serverTimestamp()});
  tx.update(doc(owner,'users/sender'),{ratingCount:d.ratingCount+1,ratingAvg:(d.ratingAvg*d.ratingCount+4)/(d.ratingCount+1),lastReviewId:'r_owner'});
  tx.update(doc(owner,'swap_requests/r'),{ownerRated:true});
 })));
 await seed();await env.withSecurityRulesDisabled(c=>updateDoc(doc(c.firestore(),'swap_requests/r'),{ownerRated:true}));
 await check('legacy true rated flag cannot be reused',()=>assertFails(rate(owner)));
 await seed();
 await check('new own profile can start with zero aggregates',()=>assertSucceeds(setDoc(doc(env.authenticatedContext('new').firestore(),'users/new'),{name:'New',ratingCount:0,ratingAvg:0})));
 await check('new profile cannot initialize fake ratings',()=>assertFails(setDoc(doc(env.authenticatedContext('new2').firestore(),'users/new2'),{ratingCount:10,ratingAvg:5})));
 console.log('ALL '+passed+' RATING SECURITY TESTS PASSED');
 }finally{await env.cleanup();}
})().catch(e=>{console.error(e);process.exitCode=1;});
