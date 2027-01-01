import { requireOperationId, requireReason } from './admin_callable.js';
import type { AdminOperationInput, OperationMessages } from './admin_operations.js';
import { requireDocumentId, requireOnlyKeys, requirePlainObject } from './callable_input.js';

/** O que as exclusões do Painel Administrativo (`deleteEvent` e `deleteUserAccount`) têm em comum. */

export type DeletionInput = AdminOperationInput & { readonly targetId: string };

export const deletionMessages: OperationMessages = {
  'not-found': 'O item a excluir não foi encontrado.',
  'permission-denied': 'O item não pode ser excluído pelo painel.',
  internal: 'Não foi possível concluir a exclusão.',
};

/** Payload `{<targetKey>, reason, operationId}`, sem campos extras. */
export function parseDeletionInput(
  adminUid: string,
  data: unknown,
  action: 'deleteEvent' | 'deleteUserAccount',
  targetKey: 'eventId' | 'uid',
): DeletionInput {
  const value = requirePlainObject(data);
  requireOnlyKeys(value, [targetKey, 'reason', 'operationId']);
  return {
    operationId: requireOperationId(value.operationId),
    adminUid,
    action,
    targetId: requireDocumentId(value[targetKey]),
    reason: requireReason(value.reason),
  };
}
