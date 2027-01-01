/** Erros do Admin SDK que as Functions tratam; os outros seguem para quem chamou. */

const codeOf = (error: unknown): unknown =>
  typeof error === 'object' && error !== null && 'code' in error ? error.code : undefined;

/** O `create` achou o documento já criado (código gRPC ALREADY_EXISTS). */
export const isAlreadyExists = (error: unknown): boolean => codeOf(error) === 6;

/** A conta não existe no Firebase Auth. */
export const isAccountNotFound = (error: unknown): boolean => codeOf(error) === 'auth/user-not-found';
