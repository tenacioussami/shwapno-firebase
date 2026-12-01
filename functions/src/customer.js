'use strict';
const {Router}=require('express');
const {db,auth,stamp,hash,asyncRoute,phone,text,integer,sale,quote,userJson,fail,registered,FieldValue}=require('./common');
const router=Router();
const categories=['Fruits','Vegetables','Dairy & Eggs','Meat & Fish','Pantry','Snacks','Beverages','Bakery','Household'];
const uid = req => req.identity.uid;
const userRef=req=>db().collection('users').doc(uid(req));
const addresses=req=>userRef(req).collection('addresses');
function preferences(value){if(!value||Array.isArray(value)||typeof value!=='object'||Object.keys(value).some(k=>k!=='categories')||!Array.isArray(value.categories)||value.categories.length>9||value.categories.some(c=>!categories.includes(c)))fail('Choose valid preferred categories.');return {categories:[...new Set(value.categories)]};}
router.post('/auth/register',asyncRoute(async(req,res)=>{
 const name=text(req.body.name,'full name',120),mobile=phone(req.body.phone);
 const ref=userRef(req),phoneRef=db().collection('_phones').doc(mobile);
 await db().runTransaction(async tx=>{
  const [profile,existingPhone]=await Promise.all([tx.get(ref),tx.get(phoneRef)]);
  if(profile.exists)fail('This account is already registered.',409);
  if(existingPhone.exists)fail('Phone number is already registered.',409);
  const p={name,email:req.account.email,phone:mobile,active:true,preferences:{categories:[]},orderCount:0,joined:stamp()};
  if(!p.email)fail('An email account is required.');
  tx.create(ref,p);tx.create(phoneRef,{uid:uid(req)});
 });
 const profile=(await ref.get()).data();res.status(201).json(userJson(uid(req),profile,req.account.customClaims));
}));
router.use(registered);
router.get('/auth/me',asyncRoute(async(req,res)=>res.json(userJson(uid(req),req.profile,req.account.customClaims))));
router.patch('/auth/me',asyncRoute(async(req,res)=>{
 const allowed=['name','phone','preferences'];if(Object.keys(req.body).some(k=>!allowed.includes(k)))fail('Role and email changes are not allowed here.');
 const changes={};if(req.body.name!==undefined)changes.name=text(req.body.name,'full name',120);
 if(req.body.preferences!==undefined)changes.preferences=preferences(req.body.preferences);
 await db().runTransaction(async tx=>{
  const snap=await tx.get(userRef(req));const profile=snap.data();if(!profile?.active)fail('Account is blocked.',403);
  if(req.body.phone!==undefined){
   const p=phone(req.body.phone);const ref=db().collection('_phones').doc(p);const existing=await tx.get(ref);
   if(existing.exists&&existing.data().uid!==uid(req))fail('Phone is already registered.',409);
   if(profile.phone!==p){tx.delete(db().collection('_phones').doc(profile.phone));tx.set(ref,{uid:uid(req)});changes.phone=p;}
  }
  tx.update(userRef(req),changes);
 });res.json(userJson(uid(req),{...req.profile,...changes},req.account.customClaims));
}));
router.post('/auth/logout',asyncRoute(async(req,res)=>{await auth().revokeRefreshTokens(uid(req));res.sendStatus(204);}));
router.get('/products',asyncRoute(async(req,res)=>{const snap=await db().collection('products').get();res.json(snap.docs.map(d=>({id:d.id,...d.data()})).sort((a,b)=>b.popularity-a.popularity));}));
router.get('/wishlist',asyncRoute(async(req,res)=>res.json((await userRef(req).collection('wishlist').get()).docs.map(d=>d.id))));
for(const method of ['post','delete'])router[method]('/wishlist',asyncRoute(async(req,res)=>{
 const id=text(req.body.product_id,'product id',40);if(!(await db().collection('products').doc(id).get()).exists)fail('Product not found.',404);
 const ref=userRef(req).collection('wishlist').doc(id);if(method==='post')await ref.set({savedAt:stamp()});else await ref.delete();res.sendStatus(204);
}));
function addressBody(body){return {label:text(body.label||'Home','label',50),recipient:text(body.recipient,'recipient',120),phone:phone(body.phone),street:text(body.street,'street'),area:text(body.area,'area',100),city:text(body.city||'Dhaka','city',100)};}
router.get('/addresses',asyncRoute(async(req,res)=>res.json((await addresses(req).get()).docs.map(d=>({id:d.id,...d.data()})))));
router.post('/addresses',asyncRoute(async(req,res)=>{const value=addressBody(req.body);const ref=await addresses(req).add(value);res.status(201).json({id:ref.id,...value});}));
for(const method of ['patch','delete'])router[method]('/addresses/:id',asyncRoute(async(req,res)=>{
 const ref=addresses(req).doc(req.params.id),snapshot=await ref.get();if(!snapshot.exists)fail('Address not found.',404);
 if(method==='delete'){await ref.delete();return res.sendStatus(204);}
 const value=addressBody({...snapshot.data(),...req.body});await ref.set(value);res.json({id:ref.id,...value});
}));
router.get('/orders',asyncRoute(async(req,res)=>{const snap=await db().collection('orders').where('user','==',uid(req)).get();res.json(snap.docs.map(d=>({id:d.id,...d.data()})).sort((a,b)=>b.created_at.localeCompare(a.created_at)));}));
router.get('/orders/:id',asyncRoute(async(req,res)=>{const d=await db().collection('orders').doc(req.params.id).get();if(!d.exists||d.data().user!==uid(req))fail('Order not found.',404);res.json({id:d.id,...d.data()});}));
router.post('/orders',asyncRoute(async(req,res)=>{
 const b=req.body;if(typeof b.request_id!=='string'||! /^[a-f0-9-]{36}$/i.test(b.request_id))fail('Invalid order request ID.');
 if(b.payment_method!=='cod')fail('Online payment is not connected. Choose Cash on Delivery.',503);
 if(!Array.isArray(b.items)||b.items.length<1||b.items.length>100)fail('Add 1–100 items.');
 const ids=new Set();for(const item of b.items){text(item.product_id,'product id',40);if(item.product_id.includes('/')||ids.has(item.product_id))fail('Duplicate or invalid product.');ids.add(item.product_id);integer(item.quantity,'quantity',1,99);}
 const addressId=text(b.address_id,'address id',100);if(addressId.includes('/'))fail('Invalid address.');
 const orderRef=db().collection('orders').doc(hash(uid(req)+':'+b.request_id));
 let result;
 await db().runTransaction(async tx=>{
  const existing=await tx.get(orderRef);if(existing.exists){result={id:orderRef.id,...existing.data()};return;}
  const [profile,address,...products]=await Promise.all([tx.get(userRef(req)),tx.get(addresses(req).doc(addressId)),...b.items.map(i=>tx.get(db().collection('products').doc(i.product_id)))]);
  if(!profile.data()?.active)fail('Account is blocked.',403);if(!address.exists)fail('Choose your saved address.');
  let subtotal=0;const items=products.map((s,i)=>{const p=s.data(),item=b.items[i];if(!s.exists||p.stock<item.quantity)fail('An item is out of stock. Refresh your basket.');const price=sale(p);subtotal+=price*item.quantity;return {product:s.id,name:p.name,unit:p.unit,quantity:item.quantity,price:(price/100).toFixed(2)};});
  const totals=quote(subtotal,b.coupon||'',b.delivery_option||'standard',(profile.data().orderCount||0)===0);
  const order={user:uid(req),address:{id:addressId,...address.data()},items,delivery_option:b.delivery_option||'standard',payment_method:'cod',payment_status:'unpaid',status:'confirmed',coupon:String(b.coupon||'').trim().toUpperCase(),created_at:stamp(),...totals};
  products.forEach((p,i)=>tx.update(p.ref,{stock:p.data().stock-b.items[i].quantity}));
  tx.update(userRef(req),{orderCount:FieldValue.increment(1)});tx.create(orderRef,order);result={id:orderRef.id,...order};
 });res.status(201).json(result);
}));
module.exports={router,preferences,addressBody};
