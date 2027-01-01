import assert from 'node:assert/strict';

import { HttpsError } from 'firebase-functions/v2/https';

import type { AdministrativeCallableRequest } from '../src/admin_callable.js';
import {
  OperationConflictError,
  type AdminOperationInput,
  type AdminOperationsGateway,
  type OperationFailure,
  type OperationOutcome,
  type OperationState,
} from '../src/admin_operations.js';

export const operationId = 'b7e1c2d3-4f5a-4b6c-8d7e-9f0a1b2c3d4e';
export const completedAt = new Date('2026-10-23T12:00:00.000Z');
export const reason = 'Conteúdo falso denunciado por vários usuários.';

export const adminRequest = (data: unknown): AdministrativeCallableRequest => ({
  data,
  auth: { uid: 'admin-uid', token: { admin: true } },
});

/** O documento de `adminOperations`, com os campos de cada desfecho. */
type Registro = AdminOperationInput & {
  readonly status: OperationState['status'];
  readonly failureCode?: OperationFailure;
  readonly completedAt?: Date;
  readonly finalDisabled?: boolean;
};

/** `adminOperations` de mentira, com o mesmo protocolo do gateway real. */
export class FakeAdminOperations implements AdminOperationsGateway {
  private readonly registros = new Map<string, Registro>();

  registro(id = operationId): Registro | undefined {
    return this.registros.get(id);
  }

  gravar(registro: Registro): void {
    this.registros.set(registro.operationId, registro);
  }

  async claim(input: AdminOperationInput) {
    const registro = this.registros.get(input.operationId);
    if (registro === undefined) {
      this.gravar({ ...input, status: 'pending' });
      return { isNew: true, state: { status: 'pending' as const } };
    }
    if (Object.entries(input).some(([campo, valor]) => registro[campo as keyof Registro] !== valor)) {
      throw new OperationConflictError();
    }
    return { isNew: false, state: registro as OperationState };
  }

  async finish(id: string, outcome: OperationOutcome): Promise<OperationState> {
    const registro = this.registros.get(id);
    assert.ok(registro);
    if (registro.status === 'pending') {
      const { record, ...desfecho } = { record: {}, ...outcome };
      this.gravar({ ...registro, ...record, ...desfecho, completedAt });
    }
    return this.registros.get(id) as OperationState;
  }
}

export async function assertHttpsError(
  operation: Promise<unknown>,
  code: HttpsError['code'],
  details?: unknown,
): Promise<void> {
  await assert.rejects(operation, (error: unknown) => {
    assert.ok(error instanceof HttpsError);
    assert.equal(error.code, code);
    if (details !== undefined) assert.deepEqual(error.details, details);
    return true;
  });
}
