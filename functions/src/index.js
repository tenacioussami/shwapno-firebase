'use strict';
const {initializeApp}=require('firebase-admin/app');
const {onRequest}=require('firebase-functions/v2/https');
const {defineSecret}=require('firebase-functions/params');
initializeApp();
const GROQ_API_KEY=defineSecret('GROQ_API_KEY');
exports.api=onRequest({region:'asia-south1',maxInstances:5,timeoutSeconds:60,memory:'256MiB',cors:true,secrets:[GROQ_API_KEY]},require('./app').createApp({getAiKey:()=>GROQ_API_KEY.value()}));
