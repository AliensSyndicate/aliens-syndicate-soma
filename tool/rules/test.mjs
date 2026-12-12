import {initializeTestEnvironment,assertFails,assertSucceeds} from '@firebase/rules-unit-testing'
import {doc,serverTimestamp,getDoc,setDoc,updateDoc,collection,getDocs,deleteDoc,setLogLevel} from 'firebase/firestore'
import {randomUUID} from 'node:crypto'
import {readFile} from 'node:fs/promises'
setLogLevel('silent')
const env=await initializeTestEnvironment({projectId:'demo-bruci',firestore:{rules:await readFile('../../firestore.rules','utf8')}})
try{
 const a=env.authenticatedContext('a').firestore()
 const b=env.authenticatedContext('b').firestore()
 const guest=env.unauthenticatedContext().firestore()
 const user=doc(a,'users/a')
 const ledger='users/a/data/ledger'
 const ref=doc(a,ledger)
 const record={uid:'a',revision:1,payload:'{}',operation:randomUUID(),updatedAt:serverTimestamp()}
 await assertSucceeds(setDoc(user,{uid:'a',name:'A',email:'',photo:'',provider:'google.com',createdAt:serverTimestamp(),updatedAt:serverTimestamp()}))
 await assertSucceeds(getDoc(user))
 await assertFails(getDoc(doc(b,'users/a')))
 await assertFails(getDocs(collection(a,'users')))
 await assertFails(updateDoc(user,{uid:'b',updatedAt:serverTimestamp()}))
 await assertFails(updateDoc(user,{admin:true,updatedAt:serverTimestamp()}))
 await assertFails(getDoc(doc(guest,ledger)))
 await assertFails(setDoc(doc(b,ledger),record))
 await assertSucceeds(setDoc(ref,record))
 await assertSucceeds(getDoc(ref))
 await assertFails(getDoc(doc(b,ledger)))
 await assertFails(updateDoc(ref,{revision:2,updatedAt:serverTimestamp()}))
 await assertFails(setDoc(ref,{...record,operation:randomUUID(),revision:3}))
 await assertSucceeds(setDoc(ref,{...record,operation:randomUUID(),revision:2}))
 await assertFails(deleteDoc(ref))
 console.log('15 verificações de regras aprovadas')
}finally{await env.cleanup()}
