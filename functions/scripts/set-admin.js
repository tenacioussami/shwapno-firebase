'use strict';
// Trusted project-owner CLI only. Not exported as an HTTP endpoint.
const {initializeApp}=require('firebase-admin/app');
const {getAuth}=require('firebase-admin/auth');
const {getFirestore}=require('firebase-admin/firestore');
const args=process.argv.slice(2);const uid=args[args.indexOf('--uid')+1],phone=args[args.indexOf('--phone')+1];
if(!args.includes('--uid')||!args.includes('--phone')||!uid||!/^01[3-9]\d{8}$/.test(phone)){console.error('Usage: node scripts/set-admin.js --uid FIREBASE_AUTH_UID --phone 01712345678');process.exit(1);}
initializeApp();
(async()=>{
 const auth=getAuth(),db=getFirestore(),u=await auth.getUser(uid);if(!u.email||u.disabled)throw Error('Use an active email account.');
 await db.runTransaction(async tx=>{const ref=db.collection('users').doc(uid),p=db.collection('_phones').doc(phone);const [profile,existing]=await Promise.all([tx.get(ref),tx.get(p)]);if(existing.exists&&existing.data().uid!==uid)throw Error('Phone belongs to another account.');if(profile.exists&&profile.data().phone!==phone)tx.delete(db.collection('_phones').doc(profile.data().phone));tx.set(p,{uid});tx.set(ref,{name:u.displayName||profile.data()?.name||'Administrator',email:u.email,phone,active:true,preferences:profile.data()?.preferences||{categories:[]},orderCount:profile.data()?.orderCount||0,joined:profile.data()?.joined||new Date().toISOString()});});
 await auth.setCustomUserClaims(uid,{...u.customClaims,admin:true});await auth.revokeRefreshTokens(uid);
 console.log('Admin role granted. Sign out and sign in again.');
})().catch(e=>{console.error(e.message);process.exitCode=1;});
