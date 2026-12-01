const fs=require('fs');
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,updateDoc,deleteDoc,writeBatch,arrayUnion,serverTimestamp,runTransaction}=require('firebase/firestore');
(async()=>{
const env=await initializeTestEnvironment({projectId:'demo-dalil-test',firestore:{host:'127.0.0.1',port:8085,rules:fs.readFileSync('../../firestore.rules','utf8')}});
const owner=env.authenticatedContext('owner').firestore(), sender=env.authenticatedContext('sender').firestore(), stranger=env.authenticatedContext('stranger').firestore();
const request={ownerId:'owner',requesterId:'sender',listingId:'one',offeredListingId:'two',status:'pending',ownerRated:false,requesterRated:false};
const notification=(status='request')=>({title:'Update',body:'Details',type:status,relatedId:'r',read:false,createdAt:serverTimestamp()});
const chat=(req='')=>({requestId:req,participantIds:['owner','sender'],participantNames:{owner:'Owner',sender:'Sender'},lastMessage:'',lastMessageAt:new Date()});
let passed=0;async function check(name,fn){await fn();console.log('PASS '+name);passed++;}
try{
await env.clearFirestore();await env.withSecurityRulesDisabled(async c=>{
const db=c.firestore();for(const uid of ['owner','sender','stranger'])await setDoc(doc(db,'users/'+uid),{name:uid,ratingAvg:0,ratingCount:0});
await setDoc(doc(db,'listings/one'),{ownerId:'owner',status:'available',title:'One'});
await setDoc(doc(db,'listings/two'),{ownerId:'sender',status:'available',title:'Two'});
});
await check('own FCM token array is writable',()=>assertSucceeds(updateDoc(doc(owner,'users/owner'),{fcmTokens:arrayUnion('test-token')})));
await check('foreign FCM token array not writable',()=>assertFails(updateDoc(doc(sender,'users/owner'),{fcmTokens:arrayUnion('bad')})));
await check('favorites add own path',()=>assertSucceeds(setDoc(doc(owner,'users/owner/favorites/one'),{addedAt:serverTimestamp()})));
await check('favorites delete own path',()=>assertSucceeds(deleteDoc(doc(owner,'users/owner/favorites/one'))));
await check('cannot add foreign favorite',()=>assertFails(setDoc(doc(sender,'users/owner/favorites/one'),{addedAt:serverTimestamp()})));
await check('listing create own',()=>assertSucceeds(setDoc(doc(owner,'listings/three'),{ownerId:'owner',status:'available',title:'Three'})));
await check('listing edit/add photo own',()=>assertSucceeds(updateDoc(doc(owner,'listings/three'),{title:'Edited',images:arrayUnion('photo')})));
await check('listing ownership immutable',()=>assertFails(updateDoc(doc(owner,'listings/three'),{ownerId:'stranger'})));
await check('foreign listing cannot be edited',()=>assertFails(updateDoc(doc(sender,'listings/three'),{title:'Hacked'})));
await check('listing delete own',()=>assertSucceeds(deleteDoc(doc(owner,'listings/three'))));
await check('new request and owner notification atomic',()=>{const b=writeBatch(sender);b.set(doc(sender,'swap_requests/r'),request);b.set(doc(sender,'users/owner/notifications/new'),notification());return assertSucceeds(b.commit());});
await check('request owner accepts with requester notification',()=>{const b=writeBatch(owner);b.update(doc(owner,'swap_requests/r'),{status:'accepted'});b.set(doc(owner,'users/sender/notifications/accepted'),notification());return assertSucceeds(b.commit());});
await check('nonparticipant cannot notify another user',()=>assertFails(setDoc(doc(stranger,'users/owner/notifications/spam'),notification())));
await check('cannot notify unrelated target',()=>assertFails(setDoc(doc(owner,'users/stranger/notifications/spam'),notification())));
await check('recipient marks notification read',()=>assertSucceeds(updateDoc(doc(sender,'users/sender/notifications/accepted'),{read:true})));
await check('recipient cannot rewrite notification body',()=>assertFails(updateDoc(doc(sender,'users/sender/notifications/accepted'),{body:'Hacked'})));
await check('missing chat may be read for create-if-absent',()=>assertSucceeds(getDoc(doc(owner,'chats/r'))));
await check('request chat created by owner',()=>assertSucceeds(setDoc(doc(owner,'chats/r'),chat('r'))));
await check('requester reads request chat',()=>assertSucceeds(getDoc(doc(sender,'chats/r'))));
await check('stranger cannot read existing chat',()=>assertFails(getDoc(doc(stranger,'chats/r'))));
await check('direct chat creation',()=>assertSucceeds(setDoc(doc(sender,'chats/direct_owner_sender'),chat())));
await check('creation transaction sees existing direct chat',()=>assertSucceeds(runTransaction(sender,async t=>{await t.get(doc(sender,'chats/direct_owner_sender'));})));
await check('participants cannot replace chat participants',()=>assertFails(updateDoc(doc(owner,'chats/r'),{participantIds:['owner','stranger']})));
await check('message+preview batch succeeds',()=>{const b=writeBatch(sender);b.set(doc(sender,'chats/r/messages/m'),{senderId:'sender',text:'Hello',createdAt:serverTimestamp()});b.update(doc(sender,'chats/r'),{lastMessage:'Hello',lastMessageAt:serverTimestamp()});return assertSucceeds(b.commit());});
await check('stranger cannot send into chat',()=>assertFails(setDoc(doc(stranger,'chats/r/messages/bad'),{senderId:'stranger',text:'Bad',createdAt:serverTimestamp()})));
await check('cannot impersonate sender',()=>assertFails(setDoc(doc(owner,'chats/r/messages/bad'),{senderId:'sender',text:'Bad',createdAt:serverTimestamp()})));
await check('no request chat for an invented request',()=>assertFails(setDoc(doc(owner,'chats/fake'),chat('fake'))));
await env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),'swap_requests/cancel'),request));
await check('requester cancels pending request',()=>assertSucceeds(updateDoc(doc(sender,'swap_requests/cancel'),{status:'cancelled'})));
await env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),'swap_requests/decline'),request));
await check('owner declines pending request',()=>assertSucceeds(updateDoc(doc(owner,'swap_requests/decline'),{status:'declined'})));
console.log('ALL '+passed+' WRITE AUDIT TESTS PASSED');
}finally{await env.cleanup();}
})().catch(e=>{console.error(e);process.exitCode=1;});
