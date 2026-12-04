// Verificação no projeto Firebase REAL (não emulador), com contas fictícias
// criadas e removidas pelo próprio script. Uso:
//   node tests/rules/real_backend_check.mjs
import { initializeApp, deleteApp } from 'firebase/app';
import { getAuth, createUserWithEmailAndPassword, deleteUser, signOut } from 'firebase/auth';
import {
  getFirestore, collection, doc, addDoc, getDoc, getDocs, updateDoc, deleteDoc, query, where,
} from 'firebase/firestore';

const config = {
  apiKey: 'AIzaSyDmEQQuFtsq43VcH7-KRuC81bZbk_Ywr64',
  appId: '1:1074932371452:android:7bb4876e562c4656db2c79',
  projectId: 'minhas-leituras-m2-051f',
};
const stamp = Date.now();
const log = (s) => console.log(s);

async function session(name) {
  const app = initializeApp(config, name);
  const auth = getAuth(app);
  const cred = await createUserWithEmailAndPassword(auth, `verif-${name}-${stamp}@example.com`, 'senha-teste-123');
  return { app, auth, db: getFirestore(app), user: cred.user };
}

const a = await session('a');
const b = await session('b');
log(`projeto: ${config.projectId} (Firebase real)`);
log(`cadastro A ok uid=${a.user.uid}`);
log(`cadastro B ok uid=${b.user.uid}`);

const col = collection(a.db, 'readings');
const ref = await addDoc(col, {
  ownerId: a.user.uid, title: 'Verificação - Dom Casmurro', author: 'Machado de Assis',
  isbn: null, status: 'quero_ler', updatedAtMs: stamp,
});
log(`PERMITIDO create  A readings/${ref.id}`);
const mine = await getDocs(query(col, where('ownerId', '==', a.user.uid)));
log(`PERMITIDO list    A where ownerId==A -> ${mine.size} doc(s)`);
await updateDoc(ref, { status: 'lido', updatedAtMs: stamp + 1 });
log(`PERMITIDO update  A status=${(await getDoc(ref)).data().status}`);

for (const [op, fn] of [
  ['get   ', () => getDoc(doc(b.db, 'readings', ref.id))],
  ['update', () => updateDoc(doc(b.db, 'readings', ref.id), { title: 'invadido' })],
  ['delete', () => deleteDoc(doc(b.db, 'readings', ref.id))],
  ['list  ', () => getDocs(collection(b.db, 'readings'))],
]) {
  try {
    await fn();
    log(`ERRO: B conseguiu ${op}`);
    process.exitCode = 1;
  } catch (e) {
    log(`NEGADO    ${op} B readings/${ref.id} -> ${e.code}`);
  }
}

await deleteDoc(ref);
log(`PERMITIDO delete  A readings/${ref.id}; restante=${(await getDocs(query(col, where('ownerId', '==', a.user.uid)))).size}`);
await deleteUser(a.user);
await deleteUser(b.user);
log('limpeza: contas fictícias A e B removidas');
await deleteApp(a.app);
await deleteApp(b.app);
process.exit(process.exitCode ?? 0);
