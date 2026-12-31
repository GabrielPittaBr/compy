import { FieldValue, getFirestore, Timestamp, type DocumentData } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';

import { moderationRecordExpiresAt } from './retention.js';

/**
 * Protocolo comum às operações do Painel Administrativo que mudam algo
 * (suspender, reativar, excluir conta, excluir evento). Cada uma vira um
 * registro em `adminOperations/{operationId}` — quem pediu, o quê e por quê —
 * que nenhum cliente lê.
 *
 * O registro também torna a repetição segura: o painel reenvia o mesmo
 * `operationId` quando não sabe se a chamada anterior chegou ao fim. Uma
 * operação já fechada devolve o mesmo desfecho, sem agir de novo; uma que
 * ficou no meio é executada outra vez e termina o que faltou.
 */

/** O pedido, gravado como veio. */
export interface AdminOperationInput {
  readonly operationId: string;
  readonly adminUid: string;
  readonly action: 'suspend' | 'reactivate' | 'deleteEvent' | 'deleteUserAccount';
  /** O alvo: a suspensão grava em `targetUid`; as exclusões, em `targetId`. */
  readonly targetUid?: string;
  readonly targetId?: string;
  readonly reason: string;
}

const failureCodes = ['not-found', 'permission-denied', 'failed-precondition', 'internal'] as const;
export type OperationFailure = (typeof failureCodes)[number];

export type OperationOutcome =
  /** [record] são campos a mais para o registro, próprios da ação. */
  | { readonly status: 'succeeded'; readonly record?: Readonly<Record<string, unknown>> }
  | { readonly status: 'failed'; readonly failureCode: OperationFailure };

export type OperationState =
  | { readonly status: 'pending' }
  | { readonly status: 'succeeded'; readonly completedAt: Date }
  | { readonly status: 'failed'; readonly failureCode: OperationFailure };

export interface AdminOperationsGateway {
  /**
   * Registra o pedido ou, se o `operationId` já existe, devolve em que pé ele
   * está. Lança [OperationConflictError] se o registrado é outro pedido.
   */
  claim(input: AdminOperationInput): Promise<{ readonly isNew: boolean; readonly state: OperationState }>;
  /** Fecha uma operação pending (a já fechada não muda) e devolve o que ficou gravado. */
  finish(operationId: string, outcome: OperationOutcome): Promise<OperationState>;
}

export class OperationConflictError extends Error {
  constructor() {
    super('operationId já está associado a parâmetros diferentes.');
    this.name = 'OperationConflictError';
  }
}

class OperationRefusal extends Error {
  constructor(readonly code: OperationFailure) {
    super(`Operação recusada: ${code}.`);
    this.name = 'OperationRefusal';
  }
}

/** Recusa definitiva: a operação fecha como `failed`, e a repetição devolve a mesma falha. */
export function refuseOperation(code: OperationFailure): never {
  throw new OperationRefusal(code);
}

/** O que o Administrador lê em cada falha; `internal` serve para as que não têm texto próprio. */
export type OperationMessages = { readonly internal: string } & Readonly<Partial<Record<OperationFailure, string>>>;

/**
 * Registra a operação, chama [execute] e grava o desfecho. Devolve quando ela
 * terminou, em ISO 8601.
 *
 * [execute] precisa aguentar rodar de novo sobre o que já foi feito. Recusa
 * com [refuseOperation]; qualquer outro erro deixa a operação pending, porque
 * parte dela pode ter acontecido. `isNew` separa "não existe" de "a tentativa
 * anterior já apagou". O que [execute] devolver vai para o registro.
 */
export async function runAdminOperation(
  operations: AdminOperationsGateway,
  input: AdminOperationInput,
  messages: OperationMessages,
  execute: (context: { readonly isNew: boolean }) => Promise<Readonly<Record<string, unknown>> | void>,
): Promise<string> {
  const pending = (message: string) => new HttpsError('internal', message, { operationStatus: 'pending' });

  const settle = (state: OperationState): string => {
    if (state.status === 'succeeded') return state.completedAt.toISOString();
    if (state.status === 'pending') throw pending(messages.internal);
    const { failureCode } = state;
    throw new HttpsError(failureCode, messages[failureCode] ?? messages.internal, { operationStatus: 'failed' });
  };

  let claimed;
  try {
    claimed = await operations.claim(input);
  } catch (error) {
    if (error instanceof OperationConflictError) {
      throw new HttpsError('already-exists', 'operationId já está associado a outra operação.');
    }
    throw pending('Não foi possível registrar a operação administrativa.');
  }
  if (claimed.state.status !== 'pending') return settle(claimed.state);

  let outcome: OperationOutcome;
  try {
    const record = await execute({ isNew: claimed.isNew });
    outcome = { status: 'succeeded', ...(record ? { record } : {}) };
  } catch (error) {
    if (!(error instanceof OperationRefusal)) throw pending(messages.internal);
    outcome = { status: 'failed', failureCode: error.code };
  }

  let state;
  try {
    state = await operations.finish(input.operationId, outcome);
  } catch {
    // Manter pending é mais seguro do que inventar um resultado: a repetição
    // com o mesmo operationId descobre o estado real.
    throw pending(messages.internal);
  }
  return settle(state);
}

function stateOf(data: DocumentData | undefined): OperationState {
  const { status, failureCode, completedAt } = data ?? {};
  if (status === 'pending') return { status };
  if (status === 'succeeded' && completedAt instanceof Timestamp) return { status, completedAt: completedAt.toDate() };
  if (status === 'failed') {
    return { status, failureCode: failureCodes.find((code) => code === failureCode) ?? 'internal' };
  }
  throw new Error('Registro administrativo ausente ou com formato inválido.');
}

export function createFirestoreAdminOperationsGateway(): AdminOperationsGateway {
  const firestore = getFirestore();
  const collection = firestore.collection('adminOperations');
  return {
    claim: async ({ operationId, ...request }) => firestore.runTransaction(async (transaction) => {
      const reference = collection.doc(operationId);
      const stored = (await transaction.get(reference)).data();
      if (stored === undefined) {
        transaction.create(reference, {
          ...request,
          status: 'pending',
          createdAt: FieldValue.serverTimestamp(),
          // Registro de moderação: 5 anos, depois a política de TTL apaga.
          expiresAt: moderationRecordExpiresAt(),
        });
        return { isNew: true, state: { status: 'pending' as const } };
      }
      if (Object.entries(request).some(([field, value]) => stored[field] !== value)) throw new OperationConflictError();
      return { isNew: false, state: stateOf(stored) };
    }),
    finish: async (operationId, outcome) => {
      const reference = collection.doc(operationId);
      const fields = outcome.status === 'failed' ? outcome : { ...outcome.record, status: outcome.status };
      await firestore.runTransaction(async (transaction) => {
        if (stateOf((await transaction.get(reference)).data()).status !== 'pending') return;
        transaction.update(reference, { ...fields, completedAt: FieldValue.serverTimestamp() });
      });
      return stateOf((await reference.get()).data());
    },
  };
}
