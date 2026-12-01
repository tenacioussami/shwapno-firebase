'use strict';
const {Router}=require('express');
const {db,auth,asyncRoute,adminOnly,registered,fail,paisa,integer,quote,stamp}=require('./common');
const router=Router();router.use(registered,adminOnly);
const list=async name=>(await db().collection(name).get()).docs.map(d=>({id:d.id,...d.data()}));
router.get('/',asyncRoute(async(req,res)=>{
 const [users,products,orders]=await Promise.all([list('users'),list('products'),list('orders')]);
 res.json({users:users.length,active_users:users.filter(u=>u.active).length,products:products.length,low_stock:products.filter(p=>p.stock<=10).length,orders:orders.length,pending_orders:orders.filter(o=>o.status!=='delivered').length,order_value:(orders.reduce((s,o)=>s+paisa(o.total),0)/100).toFixed(2),collected:(orders.filter(o=>o.payment_status==='paid').reduce((s,o)=>s+paisa(o.total),0)/100).toFixed(2)});
}));
router.get('/users',asyncRoute(async(req,res)=>{
 const q=String(req.query.q||'').toLowerCase();const users=(await list('users')).filter(u=>[u.name,u.email,u.phone].some(v=>String(v).toLowerCase().includes(q)));
 const records=await Promise.all(users.map(async u=>{const account=await auth().getUser(u.id);return {id:u.id,name:u.name,email:u.email,phone:u.phone,is_active:u.active&&!account.disabled,is_staff:account.customClaims?.admin===true,is_superuser:account.customClaims?.admin===true,orders:u.orderCount||0,joined:u.joined};}));res.json(records);
}));
router.patch('/users/:id',asyncRoute(async(req,res)=>{
 if(Object.keys(req.body).join()!=='is_active'||typeof req.body.is_active!=='boolean')fail('Send only an is_active boolean.');
 const id=req.params.id;const record=await auth().getUser(id);if(id===req.identity.uid||record.customClaims?.admin===true)fail('Administrator accounts cannot be blocked here.');
 const ref=db().collection('users').doc(id);if(!(await ref.get()).exists)fail('User not found.',404);
 const active=req.body.is_active;
 // Fail closed: disabling access in Firestore precedes Auth blocking; restoring Auth precedes Firestore access.
 if(!active)await ref.update({active:false});
 await auth().updateUser(id,{disabled:!active});await auth().revokeRefreshTokens(id);
 if(active)await ref.update({active:true});res.json({id,is_active:active});
}));
router.get('/products',asyncRoute(async(req,res)=>{const q=String(req.query.q||'').toLowerCase();res.json((await list('products')).filter(p=>p.name.toLowerCase().includes(q)));}));
router.patch('/products/:id',asyncRoute(async(req,res)=>{
 const b=req.body,changes={};if(!Object.keys(b).length||Object.keys(b).some(k=>!['price','stock','discount'].includes(k)))fail('Only price, stock and discount can be edited.');
 if(b.price!==undefined)changes.price=(paisa(b.price)/100).toFixed(2);if(b.stock!==undefined)changes.stock=integer(b.stock,'stock',0,1000000);if(b.discount!==undefined)changes.discount=integer(b.discount,'discount',0,90);
 const ref=db().collection('products').doc(req.params.id);let result;
 await db().runTransaction(async tx=>{const snap=await tx.get(ref);if(!snap.exists)fail('Product not found.',404);tx.update(ref,changes);result={id:snap.id,...snap.data(),...changes};});res.json(result);
}));
router.get('/orders',asyncRoute(async(req,res)=>{
 const orders=(await list('orders')).sort((a,b)=>b.created_at.localeCompare(a.created_at));
 res.json(await Promise.all(orders.map(async o=>{const u=(await db().collection('users').doc(o.user).get()).data()||{};return {...o,customer:{name:u.name||'',email:u.email||'',phone:u.phone||''}};})));
}));
router.patch('/orders/:id',asyncRoute(async(req,res)=>{
 const b=req.body;if(!Object.keys(b).length||Object.keys(b).some(k=>!['status','payment_status'].includes(k)))fail('Only status and payment status can be changed.');
 const ref=db().collection('orders').doc(req.params.id);let result;
 await db().runTransaction(async tx=>{
  const snap=await tx.get(ref);if(!snap.exists)fail('Order not found.',404);const o=snap.data();const steps=['confirmed','processing','out_for_delivery','delivered'];const status=b.status??o.status,payment=b.payment_status??o.payment_status;
  if(!steps.includes(status)||!['unpaid','paid'].includes(payment))fail('Invalid status.');
  if(steps.indexOf(status)<steps.indexOf(o.status)||steps.indexOf(status)>steps.indexOf(o.status)+1)fail('Advance one delivery stage at a time.');
  if(payment==='paid'&&(status!=='delivered'||o.payment_method!=='cod'))fail('Record COD only after delivery.');if(o.payment_status==='paid'&&payment!=='paid')fail('Collected payments cannot be reversed here.');
  const changes={status,payment_status:payment};tx.update(ref,changes);result={id:snap.id,...o,...changes};
 });res.json(result);
}));
module.exports={router};
