import type { DocumentData, DocumentReference, Firestore } from 'firebase-admin/firestore';

import { isAlreadyExists } from './sdk_errors.js';

/** Limite de escritas de um `WriteBatch`. */
const batchLimit = 500;

/** Cria o documento; devolve `false`, sem tocar nele, se já existia (reentrega de gatilho). */
export async function createIfAbsent(reference: DocumentReference, data: DocumentData): Promise<boolean> {
  try {
    await reference.create(data);
    return true;
  } catch (error) {
    if (isAlreadyExists(error)) return false;
    throw error;
  }
}

/** Apaga os documentos em lotes; apagar um documento que não existe não falha. */
export async function deleteDocuments(firestore: Firestore, references: readonly DocumentReference[]): Promise<void> {
  for (let start = 0; start < references.length; start += batchLimit) {
    const batch = firestore.batch();
    for (const reference of references.slice(start, start + batchLimit)) batch.delete(reference);
    await batch.commit();
  }
}
