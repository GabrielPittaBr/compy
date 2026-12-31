import { HttpsError } from 'firebase-functions/v2/https';

/**
 * Conferência do `data` das Callables. Quem chama escreve ali o que quiser:
 * nada dele é usado antes de passar por estas funções.
 */

const maxDocumentIdLength = 128;

export function invalid(message: string): never {
  throw new HttpsError('invalid-argument', message);
}

export function requirePlainObject(value: unknown, what = 'O payload'): Record<string, unknown> {
  if (value === null || typeof value !== 'object' || Array.isArray(value)) invalid(`${what} deve ser um objeto.`);
  return value as Record<string, unknown>;
}

/** Recusa campos fora de [allowed]. O que falta é recusado por quem lê cada campo. */
export function requireOnlyKeys(value: Record<string, unknown>, allowed: readonly string[], what = 'O payload'): void {
  if (Object.keys(value).some((key) => !allowed.includes(key))) invalid(`${what} contém campos não permitidos.`);
}

/** Id que vira caminho de documento: barra, `.`, `..` e `__x__` não são ids válidos. */
export function requireDocumentId(value: unknown): string {
  if (
    typeof value !== 'string'
    || value.length === 0
    || value.length > maxDocumentIdLength
    || value.trim() !== value
    || value.includes('/')
    || value === '.'
    || value === '..'
    || /^__.*__$/u.test(value)
  ) {
    invalid('O identificador informado é inválido.');
  }
  return value;
}
