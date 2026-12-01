const fs=require('fs');
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,updateDoc,serverTimestamp,Timestamp}=require('firebase/firestore');
(async()=>{
 const env=await initializeTestEnvironment({projectId:'demo-dalil-test',firestore:{host:'127.0.0.1',port:8085,rules:fs.readFileSync('firestore.rules','utf8')}});
 let count=0; async function check(label,f){await f();console.log('PASS '+label);count++;}
 const a=env.authenticatedContext('a').firestore(),b=env.authenticatedContext('b').firestore(),x=env.authenticatedContext('x').firestore();
 try {
 await env.clearFirestore();
 await env.withSecurityRulesDisabled(async c=>{
  await setDoc(doc(c.firestore(),'chats/c'),{participantIds:['a','b'],lastMessage:'hi',lastMessageAt:Timestamp.now(),lastSenderId:'b'});
  await setDoc(doc(c.firestore(),'swap_requests/done'),{ownerId:'a',requesterId:'b',status:'completed'});
  await setDoc(doc(c.firestore(),'swap_requests/pending'),{ownerId:'a',requesterId:'b',status:'pending'});
 });
 await check('participant writes own read marker',()=>assertSucceeds(updateDoc(doc(a,'chats/c'),{'readAt.a':serverTimestamp()})));
 await check('participant cannot write counterpart marker',()=>assertFails(updateDoc(doc(a,'chats/c'),{'readAt.b':serverTimestamp()})));
 await check('stranger cannot mark read',()=>assertFails(updateDoc(doc(x,'chats/c'),{'readAt.x':serverTimestamp()})));
 await check('cannot use future read marker',()=>assertFails(updateDoc(doc(a,'chats/c'),{'readAt.a':Timestamp.fromMillis(Date.now()+86400000)})));
 await check('own last sender allowed',()=>assertSucceeds(updateDoc(doc(a,'chats/c'),{lastMessage:'reply',lastMessageAt:serverTimestamp(),lastSenderId:'a'})));
 await check('cannot spoof last sender',()=>assertFails(updateDoc(doc(a,'chats/c'),{lastSenderId:'b'})));
 await check('read marker cannot change participants',()=>assertFails(updateDoc(doc(a,'chats/c'),{'readAt.a':serverTimestamp(),participantIds:['a','x']})));
 await check('completed proof owner creates for own profile',()=>assertSucceeds(setDoc(doc(a,'users/a/completed_swaps/done'),{completed:true})));
 await check('completed proof owner creates for counterpart',()=>assertSucceeds(setDoc(doc(a,'users/b/completed_swaps/done'),{completed:true})));
 await check('proof repair idempotent',()=>assertSucceeds(setDoc(doc(b,'users/a/completed_swaps/done'),{completed:true})));
 await check('signed-in third party reads count-only proof',()=>assertSucceeds(getDoc(doc(x,'users/a/completed_swaps/done'))));
 await check('stranger cannot forge proof',()=>assertFails(setDoc(doc(x,'users/a/completed_swaps/done'),{completed:true})));
 await check('pending request has no completed proof',()=>assertFails(setDoc(doc(a,'users/a/completed_swaps/pending'),{completed:true})));
 await check('proof cannot include private fields',()=>assertFails(setDoc(doc(a,'users/a/completed_swaps/done'),{completed:true,body:'private'})));
 await check('proof cannot target unrelated user',()=>assertFails(setDoc(doc(a,'users/x/completed_swaps/done'),{completed:true})));
 console.log(count+' chat/read/count checks passed');
 }finally{await env.cleanup();}
})().catch(e=>{console.error(e);process.exit(1)});
