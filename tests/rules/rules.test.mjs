// Testes das regras do Firestore no Emulator Suite.
// Executar na raiz: firebase emulators:exec --only firestore --project demo-minhas-leituras "npm --prefix tests/rules test"
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, updateDoc, deleteDoc, collection, query, where, getDocs } from 'firebase/firestore';

let env;
const A = 'usuarioA';
const B = 'usuarioB';
const leitura = (ownerId, title = 'Dom Casmurro') => ({
  ownerId,
  title,
  author: 'Machado de Assis',
  isbn: null,
  status: 'quero_ler',
  updatedAtMs: 1,
});

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-minhas-leituras',
    firestore: { rules: readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8') },
  });
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'readings/docA'), leitura(A));
  });
});

after(async () => env.cleanup());

const db = (uid) => (uid ? env.authenticatedContext(uid) : env.unauthenticatedContext()).firestore();

test('PERMITIDO: A cria leitura com ownerId = próprio UID', async () => {
  await assertSucceeds(setDoc(doc(db(A), 'readings/novo'), leitura(A, 'Iracema')));
});

test('PERMITIDO: A lê, atualiza e remove o próprio documento', async () => {
  await assertSucceeds(getDoc(doc(db(A), 'readings/docA')));
  await assertSucceeds(updateDoc(doc(db(A), 'readings/docA'), { status: 'lido' }));
  await assertSucceeds(deleteDoc(doc(db(A), 'readings/docA')));
});

test('PERMITIDO: A consulta a coleção filtrando por ownerId == A', async () => {
  await assertSucceeds(getDocs(query(collection(db(A), 'readings'), where('ownerId', '==', A))));
});

test('NEGADO: B lê o documento de A', async () => {
  await assertFails(getDoc(doc(db(B), 'readings/docA')));
});

test('NEGADO: B atualiza ou remove o documento de A', async () => {
  await assertFails(updateDoc(doc(db(B), 'readings/docA'), { title: 'invadido' }));
  await assertFails(deleteDoc(doc(db(B), 'readings/docA')));
});

test('NEGADO: B cria documento em nome de A (ownerId forjado)', async () => {
  await assertFails(setDoc(doc(db(B), 'readings/forjado'), leitura(A)));
});

test('NEGADO: A transfere o próprio documento para B', async () => {
  await assertFails(updateDoc(doc(db(A), 'readings/docA'), { ownerId: B }));
});

test('NEGADO: consulta sem filtro por ownerId', async () => {
  await assertFails(getDocs(collection(db(A), 'readings')));
});

test('NEGADO: usuário não autenticado lê o documento', async () => {
  await assertFails(getDoc(doc(db(null), 'readings/docA')));
});

test('NEGADO: criação com campo extra ou status inválido', async () => {
  await assertFails(setDoc(doc(db(A), 'readings/x1'), { ...leitura(A), admin: true }));
  await assertFails(setDoc(doc(db(A), 'readings/x2'), { ...leitura(A), status: 'roubado' }));
});
