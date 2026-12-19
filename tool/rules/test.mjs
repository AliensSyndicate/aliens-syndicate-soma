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
 await no(setDoc(doc(b,'entries/e1'),rec()))
 await no(setDoc(doc(a,'entries/e2'),rec({revision:2})))
 await no(setDoc(doc(a,'entries/e3'),rec({deleted:true})))
 await ok(setDoc(doc(a,'entries/e1'),rec()))
 await ok(setDoc(doc(a,'entries/a_settings'),rec({payload:'{"categories":{}}'})))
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
 // cartões e contas: dono pelo uid, sem campos extras, sem remoção
 const card=(over={})=>({uid:'a',name:'Nubank',holder:'MARIA S SILVA',bank:'Nubank',brand:'Visa',limit:500000,expiry:'12/30',last:'1111',closing:5,due:12,numberEnc:'c2VhbGVk',...over})
 await ok(setDoc(doc(a,'creditCards/c1'),card()))
 await ok(getDoc(doc(a,'creditCards/c1')))
 await no(getDoc(doc(b,'creditCards/c1')))
 await no(setDoc(doc(b,'creditCards/c2'),card({uid:'a'})))
 await ok(setDoc(doc(b,'creditCards/c6'),card({uid:'b'})))
 await no(setDoc(doc(a,'creditCards/c3'),card({uid:'b'})))
 await no(setDoc(doc(a,'creditCards/c4'),card({number:'4111111111111111'})))
 await no(setDoc(doc(a,'creditCards/c5'),card({limit:-1})))
 await no(updateDoc(doc(a,'creditCards/c1'),{uid:'b'}))
 await no(deleteDoc(doc(a,'creditCards/c1')))
 await ok(setDoc(doc(a,'creditCards/c1'),card({name:'Nubank 2'}),{merge:true}))
 await ok(setDoc(doc(a,'accounts/x1'),{uid:'a',name:'Conta',bank:'Itaú',type:0,agency:'0001',numberEnc:'c2VhbGVk'}))
 await no(getDoc(doc(b,'accounts/x1')))
 await no(setDoc(doc(a,'accounts/x2'),{uid:'a',name:'Conta',bank:'Itaú',type:0,agency:'0001',number:'123'}))
 await no(deleteDoc(doc(a,'accounts/x1')))
 console.log(`${checks} verificações de regras aprovadas`)
}finally{await env.cleanup()}
