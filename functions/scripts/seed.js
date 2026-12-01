'use strict';
const {initializeApp}=require('firebase-admin/app');
const {getFirestore}=require('firebase-admin/firestore');
const products=require('../../data/catalog.json');
initializeApp();
(async()=>{let created=0;for(const {id,...p}of products){try{await getFirestore().collection('products').doc(id).create(p);created++;}catch(e){if(e.code!==6&&e.code!=='already-exists')throw e;}}console.log(`${created} products created. Existing inventory preserved.`);})().catch(e=>{console.error(e.message);process.exitCode=1;});
