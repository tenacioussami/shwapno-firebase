'use strict';
const {test,before,after}=require('node:test');const assert=require('node:assert/strict');const request=require('supertest');const crypto=require('node:crypto');
const {initializeApp,deleteApp}=require('firebase-admin/app');const {getAuth}=require('firebase-admin/auth');const {getFirestore}=require('firebase-admin/firestore');
let app,adminApp,db,auth,customer,other,admin,customerToken,otherToken,adminToken,address,orderId;
const pass='Complex!Password42';
async function token(email){const r=await fetch(`http://${process.env.FIREBASE_AUTH_EMULATOR_HOST}/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=fake-api-key`,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email,password:pass,returnSecureToken:true})});const j=await r.json();assert.ok(j.idToken,JSON.stringify(j));return j.idToken;}
const call=(method,path,t,body)=>{let r=request(app)[method]('/api'+path);if(t)r=r.set('Authorization','Bearer '+t);return body?r.send(body):r;};
before(async()=>{
 adminApp=initializeApp({projectId:'demo-shwapno'});db=getFirestore();auth=getAuth();app=require('../src/app').createApp();
 for(const [uid,email]of [['customer','customer@example.com'],['other','other@example.com'],['admin','admin@example.com']])await auth.createUser({uid,email,password:pass});
 await auth.setCustomUserClaims('admin',{admin:true});customerToken=await token('customer@example.com');otherToken=await token('other@example.com');adminToken=await token('admin@example.com');
 for(const [uid,name,email,phone]of [['customer','Customer','customer@example.com','01700000001'],['other','Other','other@example.com','01700000002'],['admin','Admin','admin@example.com','01700000003']]){
  const t=uid==='admin'?adminToken:uid==='customer'?customerToken:otherToken;
  const r=await call('post','/auth/register',t,{name,phone,admin:true,is_staff:true});assert.equal(r.status,201,r.text);
 }
 await db.collection('products').doc('rice').set({name:'Rice',category:'Pantry',price:'360.00',discount:5,stock:10,unit:'5 kg',popularity:10});
});
after(async()=>{await deleteApp(adminApp);});
test('anonymous clients and unregistered profiles cannot browse',async()=>{
 assert.equal((await request(app).get('/api/health')).status,200);
 assert.equal((await call('get','/products')).status,401);
 await auth.createUser({uid:'incomplete',email:'incomplete@example.com',password:pass});assert.equal((await call('get','/products',await token('incomplete@example.com'))).status,403);
});
test('customers cannot elevate their role or use admin APIs',async()=>{
 const me=await call('get','/auth/me',customerToken);assert.equal(me.body.is_staff,false);assert.equal(me.body.id,'customer');
 assert.equal((await call('patch','/auth/me',customerToken,{is_staff:true})).status,400);
 assert.equal((await call('get','/monitor',customerToken)).status,403);
 assert.equal((await call('patch','/monitor/products/rice',customerToken,{stock:100})).status,403);
 assert.equal((await call('get','/monitor',adminToken)).status,200);
});
test('phone uniqueness and saved-address ownership',async()=>{
 assert.equal((await call('patch','/auth/me',customerToken,{phone:'01700000002'})).status,409);
 const r=await call('post','/addresses',customerToken,{label:'Home',recipient:'Customer',phone:'01700000001',street:'House 1',area:'Mirpur',city:'Dhaka'});assert.equal(r.status,201,r.text);address=r.body.id;
 assert.equal((await call('delete','/addresses/'+address,otherToken)).status,404);
});
test('transactional order totals, idempotency, ownership and payment rejection',async()=>{
 const body={request_id:crypto.randomUUID(),address_id:address,items:[{product_id:'rice',quantity:2}],delivery_option:'standard',payment_method:'cod',coupon:'WELCOME10',total:1};
 const r=await call('post','/orders',customerToken,body);assert.equal(r.status,201,r.text);assert.equal(r.body.total,'675.60');orderId=r.body.id;
 const again=await call('post','/orders',customerToken,body);assert.equal(again.body.id,orderId);assert.equal((await db.collection('products').doc('rice').get()).data().stock,8);
 assert.equal((await call('get','/orders/'+orderId,otherToken)).status,404);
 assert.equal((await call('post','/orders',customerToken,{...body,request_id:crypto.randomUUID()})).status,400);
 assert.equal((await call('post','/orders',customerToken,{...body,request_id:crypto.randomUUID(),payment_method:'bkash'})).status,503);
 assert.equal((await call('post','/orders',customerToken,{...body,request_id:crypto.randomUUID(),items:[{product_id:'rice',quantity:-1}]})).status,400);
});
test('admin can update inventory and delivery, but not tamper with totals',async()=>{
 assert.equal((await call('patch','/monitor/products/rice',adminToken,{stock:-1})).status,400);
 assert.equal((await call('patch','/monitor/products/rice',adminToken,{price:'380',stock:20,discount:10})).status,200);
 assert.equal((await call('patch','/monitor/orders/'+orderId,adminToken,{status:'delivered'})).status,400);
 for(const status of ['processing','out_for_delivery','delivered'])assert.equal((await call('patch','/monitor/orders/'+orderId,adminToken,{status})).status,200);
 assert.equal((await call('patch','/monitor/orders/'+orderId,adminToken,{payment_status:'paid'})).status,200);
 assert.equal((await call('patch','/monitor/orders/'+orderId,adminToken,{total:'1'})).status,400);
});
test('AI remains customer-accessible and fails honestly when unconfigured',async()=>{assert.equal((await call('post','/ai/assistant',customerToken,{message:'Rice please'})).status,503);});
test('blocking disables Auth, invalidates sessions and preserves order history',async()=>{
 assert.equal((await call('patch','/monitor/users/admin',adminToken,{is_active:false})).status,400);
 assert.equal((await call('patch','/monitor/users/customer',adminToken,{is_active:false})).status,200);
 assert.equal((await call('get','/products',customerToken)).status,401);
 assert.equal((await db.collection('orders').doc(orderId).get()).exists,true);
 assert.equal((await call('patch','/monitor/users/customer',adminToken,{is_active:true})).status,200);
 customerToken=await token('customer@example.com');assert.equal((await call('get','/products',customerToken)).status,200);
});
