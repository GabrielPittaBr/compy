import type { Firestore } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';

import { deleteDocuments } from './firestore_writes.js';

/**
 * O que é só da pessoa e some com a conta dela. A exclusão pelo painel apaga
 * na hora, e a limpeza (account_cleanup.ts) passa de novo depois, para
 * qualquer exclusão.
 */

/** Fotos de perfil em `users/{uid}/` no Storage. */
export async function deleteProfilePhotos(uid: string): Promise<void> {
  await getStorage().bucket().deleteFiles({ prefix: `users/${uid}/` });
}

/**
 * A reserva do @username, o perfil e as subcoleções dele. A reserva é
 * procurada pelo uid, e não derivada do handle: numa repetição o perfil (e com
 * ele o handle) pode já ter sido apagado.
 */
export async function deleteProfileDocuments(firestore: Firestore, uid: string): Promise<void> {
  const usernames = await firestore.collection('usernames').where('uid', '==', uid).get();
  await deleteDocuments(firestore, usernames.docs.map((doc) => doc.ref));
  await firestore.recursiveDelete(firestore.collection('users').doc(uid));
}
