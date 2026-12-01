'use strict';
const {getFirestore, FieldValue} = require('firebase-admin/firestore');
const {getAuth} = require('firebase-admin/auth');
const crypto = require('node:crypto');
class ApiError extends Error { constructor(status, message) {super(message); this.status = status;} }
const fail = (message, status=400) => {throw new ApiError(status, message);};
const db = () => getFirestore();
const auth = () => getAuth();
const stamp = () => new Date().toISOString();
const hash = x => crypto.createHash('sha256').update(x).digest('hex');
const asyncRoute = fn => (req,res,next) => Promise.resolve(fn(req,res,next)).catch(next);
const phone = value => {
 const s=String(value||'').replace(/[ -]/g,'').replace(/^\+88/,'');
 if(!/^01[3-9]\d{8}$/.test(s)) fail('Enter an 11-digit Bangladesh mobile number.');
 return s;
};
const text = (v,label,max=250) => {if(typeof v!=='string'||!v.trim()||v.trim().length>max) fail(`Enter a valid ${label}.`);return v.trim();};
const integer = (v,label,min,max) => {if(!Number.isSafeInteger(v)||v<min||v>max)fail(`Invalid ${label}.`);return v;};
const paisa = v => {
 const s=String(v); if(!/^\d+(\.\d{1,2})?$/.test(s))fail('Use a positive amount with up to two decimal places.');
 const [a,b='']=s.split('.'); const n=Number(a)*100+Number(b.padEnd(2,'0'));
 if(!Number.isSafeInteger(n)||n<=0||n>100000000)fail('Invalid price.');return n;
};
const money = n => (n/100).toFixed(2);
const sale = p => Math.round(paisa(p.price)*(100-p.discount)/100);
function quote(subtotal,coupon='',delivery='standard',eligible=true) {
 if(!['standard','express'].includes(delivery))fail('Choose a valid delivery option.');
 coupon=String(coupon).trim().toUpperCase();let discount=0;
 if(coupon){if(coupon!=='WELCOME10')fail('Unknown coupon.');if(!eligible)fail('WELCOME10 is for your first order.');if(subtotal<50000)fail('Spend at least ৳500 to use WELCOME10.');discount=Math.min(Math.round(subtotal/10),15000);}
 const fee=delivery==='express'?10000:subtotal>=100000?0:6000;
 return {subtotal:money(subtotal),discount:money(discount),delivery:money(fee),total:money(subtotal-discount+fee)};
}
const userJson=(uid,p,claims={})=>({id:uid,name:p.name,email:p.email,phone:p.phone,preferences:p.preferences||{},is_staff:claims.admin===true,is_superuser:claims.admin===true,is_active:p.active!==false});
async function signedIn(req,res,next){
 try {
  const token=/^Bearer (.+)$/.exec(req.headers.authorization||'')?.[1];if(!token)throw new Error();
  req.identity=await auth().verifyIdToken(token,true);
  const record=await auth().getUser(req.identity.uid);if(record.disabled)throw new Error();
  req.account=record;
 } catch {return res.status(401).json({detail:'Sign in with an active registered account.'});}
 next();
}
async function registered(req,res,next){
 try {const snap=await db().collection('users').doc(req.identity.uid).get();if(!snap.exists||snap.data().active!==true)throw new Error();req.profile=snap.data();}
 catch{return res.status(403).json({detail:'Complete registration or contact your administrator.'});}
 next();
}
function adminOnly(req,res,next){if(req.account.customClaims?.admin!==true)return res.status(403).json({detail:'Administrator access is required.'});next();}
async function throttle(uid,kind,max=30){
 const slot=Math.floor(Date.now()/3600000);const ref=db().collection('_limits').doc(hash(uid+':'+kind+':'+slot));
 await db().runTransaction(async tx=>{const snap=await tx.get(ref);const n=snap.data()?.count||0;if(n>=max)fail('Too many requests. Try again later.',429);tx.set(ref,{count:n+1,expiresAt:new Date((slot+2)*3600000)});});
}
module.exports={ApiError,fail,db,auth,stamp,hash,asyncRoute,phone,text,integer,paisa,money,sale,quote,userJson,signedIn,registered,adminOnly,throttle,FieldValue};
