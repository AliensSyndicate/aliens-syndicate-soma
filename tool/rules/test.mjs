import {initializeTestEnvironment,assertFails,assertSucceeds} from '@firebase/rules-unit-testing'
import {doc,serverTimestamp,getDoc,setDoc,updateDoc,collection,query,where,getDocs,deleteDoc,setLogLevel} from 'firebase/firestore'
import {randomUUID} from 'node:crypto'
import {readFile} from 'node:fs/promises'
setLogLevel('silent')
const env=await initializeTestEnvironment({projectId:'demo-soma',firestore:{rules:await readFile('../../firestore.rules','utf8')}})
let checks=0
const ok=async p=>{await assertSucceeds(p);checks++}
const no=async p=>{await assertFails(p);checks++}
try{
 const a=env.authenticatedContext('a').firestore()
 const b=env.authenticatedContext('b').firestore()
 const guest=env.unauthenticatedContext().firestore()
 const rec=(over={})=>({uid:'a',deleted:false,payload:'{}',revision:1,operation:randomUUID(),updatedAt:serverTimestamp(),...over})
 await ok(setDoc(doc(a,'users/a'),{uid:'a',name:'A',email:'',photo:'',provider:'google.com',createdAt:serverTimestamp(),updatedAt:serverTimestamp()}))
 await ok(getDoc(doc(a,'users/a')))
 await no(getDoc(doc(b,'users/a')))
 await no(getDocs(collection(a,'users')))
 await no(getDoc(doc(guest,'entries/e1')))
 // criação por atividade
 await no(setDoc(doc(b,'entries/e1'),rec()))
 await no(setDoc(doc(a,'entries/e2'),rec({revision:2})))
 await no(setDoc(doc(a,'entries/e3'),rec({deleted:true})))
 await ok(setDoc(doc(a,'entries/e1'),rec()))
 await ok(setDoc(doc(a,'entries/a_settings'),rec({payload:'{"categories":{}}'})))
 // leitura
 await ok(getDoc(doc(a,'entries/e1')))
 await no(getDoc(doc(b,'entries/e1')))
 await ok(getDocs(query(collection(a,'entries'),where('uid','==','a'))))
 await ok(getDocs(query(collection(b,'entries'),where('uid','==','b'))))
 await no(getDocs(collection(a,'entries')))
 // alteração e remoção (registro removido vira vazio)
 await no(setDoc(doc(b,'entries/e1'),rec({revision:2})))
 await ok(setDoc(doc(a,'entries/e1'),rec({revision:2})))
 await no(setDoc(doc(a,'entries/e1'),rec({revision:2,operation:randomUUID()})))
 await ok(setDoc(doc(a,'entries/e1'),rec({deleted:true,payload:'',revision:3})))
 await no(setDoc(doc(a,'entries/e1'),rec({deleted:true,revision:4})))
 await no(deleteDoc(doc(a,'entries/e1')))
 // livro antigo: só leitura do dono
 await ok(getDoc(doc(a,'users/a/data/ledger')))
 await no(setDoc(doc(a,'users/a/data/ledger'),rec()))
 await no(getDoc(doc(b,'users/a/data/ledger')))
 console.log(`${checks} verificações de regras aprovadas`)
}finally{await env.cleanup()}
