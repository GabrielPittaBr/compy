import { HttpsError } from 'firebase-functions/v2/https';

import { invalid } from './callable_input.js';
import { administrativeFunctionsRegion } from './config.js';

/** O que toda Callable do Painel Administrativo exige de quem chama e do que chega. */

/** The production deployment must reject invalid App Check attestations. */
export const administrativeCallableOptions = {
  region: administrativeFunctionsRegion,
  enforceAppCheck: true,
} as const;

export interface AdministrativeCallableRequest {
  data: unknown;
  auth?: {
    uid: string;
    token: Record<string, unknown>;
  };
}

const maxFirebaseAuthUidLength = 128;
const operationIdPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/iu;

/** Devolve o uid do Administrador que chamou. */
export function requireAdministrator(request: AdministrativeCallableRequest): string {
  if (request.auth === undefined) {
    throw new HttpsError('unauthenticated', 'É necessário autenticar-se para acessar esta operação.');
  }
  if (request.auth.token.admin !== true) {
    throw new HttpsError('permission-denied', 'Esta operação exige uma conta administrativa.');
  }
  return request.auth.uid;
}

export function requireUid(value: unknown): string {
  if (typeof value !== 'string' || value.length === 0 || value.length > maxFirebaseAuthUidLength || value.trim() !== value) {
    invalid('O UID informado é inválido.');
  }
  return value;
}

/** Motivo de uma operação, sem espaços sobrando. */
export function requireReason(value: unknown): string {
  if (typeof value !== 'string') invalid('O motivo informado é inválido.');
  const normalized = value.trim().replace(/\s+/gu, ' ');
  if (normalized.length < 10 || normalized.length > 500) invalid('O motivo deve ter de 10 a 500 caracteres.');
  return normalized;
}

export function requireOperationId(value: unknown): string {
  if (typeof value !== 'string' || !operationIdPattern.test(value)) {
    invalid('operationId deve ser um UUID v4 válido.');
  }
  return value.toLowerCase();
}
