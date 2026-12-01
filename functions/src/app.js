'use strict';
const express=require('express');
const {signedIn,ApiError}=require('./common');
function createApp({getAiKey=()=>''}={}){
 const app=express();app.disable('x-powered-by');app.use(express.json({limit:'64kb'}));
 // Hosting forwards /api/*; direct function testing may omit /api.
 app.use((req,res,next)=>{req.url=req.url.replace(/^\/api(?=\/|$)/,'')||'/';next();});
 app.get('/health',(_,res)=>res.json({ok:true,service:'Shwapno Firebase'}));
 app.use(signedIn);
 app.use(require('./customer').router);
 app.use('/monitor',require('./admin').router);
 app.use(require('./ai').createAiRouter(getAiKey));
 app.use((req,res)=>res.status(404).json({detail:'Endpoint not found.'}));
 app.use((error,req,res,next)=>{if(error instanceof ApiError)return res.status(error.status).json({detail:error.message});console.error('Shwapno request failed:',error.code||error.name);res.status(500).json({detail:'Request failed. Please try again.'});});
 return app;
}
module.exports={createApp};
