import { getAuth } from 'firebase-admin/auth';
import { HttpsError, onCall } from 'firebase-functions/v2/https';

import {
  administrativeCallableOptions,
  requireAdministrator,
  requireOperationId,
  requireReason,
  requireUid,
  type AdministrativeCallableRequest,
} from './admin_callable.js';
import {
  createFirestoreAdminOperationsGateway,
  refuseOperation,
  runAdminOperation,
  type AdminOperationInput,
  type AdminOperationsGateway,
  type OperationMessages,
} from './admin_operations.js';
import { invalid, requireOnlyKeys, requirePlainObject } from './callable_input.js';
import { isAccountNotFound } from './sdk_errors.js';

export type UserSuspensionAction = 'suspend' | 'reactivate';

export interface SuspensionAuthUser {
  readonly uid: string;
  readonly disabled: boolean;
  readonly customClaims?: Readonly<Record<string, unknown>>;
}

export interface SuspensionAuthGateway {
  getUser(uid: string): Promise<SuspensionAuthUser>;
  updateDisabled(uid: string, disabled: boolean): Promise<void>;
  revokeRefreshTokens(uid: string): Promise<void>;
}

type SuspensionInput = AdminOperationInput & { readonly targetUid: string; readonly action: UserSuspensionAction };

export interface UserSuspensionResult {
  readonly uid: string;
  readonly disabled: boolean;
  readonly action: UserSuspensionAction;
  readonly completedAt: string;
}

const suspensionMessages: OperationMessages = {
  'not-found': 'A conta de usuário não foi encontrada.',
  'permission-denied': 'A conta alvo não pode ser alterada pelo painel.',
  'failed-precondition': 'A conta já está no estado solicitado.',
  internal: 'Não foi possível concluir a operação administrativa.',
};

function requireAction(value: unknown): UserSuspensionAction {
  if (value !== 'suspend' && value !== 'reactivate') invalid('A ação deve ser suspend ou reactivate.');
  return value;
}

function parseInput(adminUid: string, data: unknown): SuspensionInput {
  const value = requirePlainObject(data);
  requireOnlyKeys(value, ['uid', 'action', 'reason', 'operationId']);
  const targetUid = requireUid(value.uid);
  if (targetUid === adminUid) {
    throw new HttpsError('failed-precondition', 'Um Administrador não pode alterar a própria conta.');
  }
  return {
    operationId: requireOperationId(value.operationId),
    adminUid,
    targetUid,
    action: requireAction(value.action),
    reason: requireReason(value.reason),
  };
}

export function createSetUserSuspensionHandler(auth: SuspensionAuthGateway, operations: AdminOperationsGateway) {
  return async (request: AdministrativeCallableRequest): Promise<UserSuspensionResult> => {
    const input = parseInput(requireAdministrator(request), request.data);
    const { targetUid: uid, action } = input;
    const disabled = action === 'suspend';

    const completedAt = await runAdminOperation(operations, input, suspensionMessages, async ({ isNew }) => {
      // Nada foi alterado ainda: a falha aqui é definitiva.
      const target = await auth.getUser(uid)
        .catch((error) => refuseOperation(isAccountNotFound(error) ? 'not-found' : 'internal'));
      if (target.customClaims?.admin === true) refuseOperation('permission-denied');
      if (isNew && target.disabled === disabled) refuseOperation('failed-precondition');

      if (target.disabled !== disabled) await auth.updateDisabled(uid, disabled);
      // Revogar novamente é seguro e cobre uma interrupção entre disable e
      // revoke. Reativar não revoga nem restaura tokens antigos.
      if (disabled) await auth.revokeRefreshTokens(uid);
      return { finalDisabled: disabled };
    });
    return { uid, disabled, action, completedAt };
  };
}

const firebaseAuthGateway: SuspensionAuthGateway = {
  getUser: async (uid) => getAuth().getUser(uid),
  updateDisabled: async (uid, disabled) => {
    await getAuth().updateUser(uid, { disabled });
  },
  revokeRefreshTokens: async (uid) => {
    await getAuth().revokeRefreshTokens(uid);
  },
};

export const setUserSuspension = onCall(administrativeCallableOptions, (request) =>
  createSetUserSuspensionHandler(firebaseAuthGateway, createFirestoreAdminOperationsGateway())(request),
);
