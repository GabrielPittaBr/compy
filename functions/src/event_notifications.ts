import { FieldValue, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { onDocumentUpdated } from 'firebase-functions/v2/firestore';

import { administrativeFunctionsRegion } from './config.js';
import { creatorIdOf, participantIdsOf } from './event_documents.js';
import { createIfAbsent } from './firestore_writes.js';
import { mapInParallel } from './parallel.js';
import { notificationExpiresAt } from './retention.js';

/** Id determinístico: a reentrega do gatilho não duplica a notificação. */
export const eventEndedNotificationId = (eventId: string) => `eventEnded_${eventId}`;

/** Id determinístico do aviso de cancelamento, no mesmo esquema do `eventEnded_`. */
export const eventCancelledNotificationId = (eventId: string) => `eventCancelled_${eventId}`;

export interface EventCancelledNotice {
  readonly eventId: string;
  readonly eventTitle: string;
  readonly sport: string;
  /** Vazio quando a conta de quem organizava foi excluída. */
  readonly creatorId: string;
  readonly reason: string | null;
}

/**
 * O documento do aviso `eventCancelled`. [cancelledBy] só vem quando quem
 * organizava excluiu o evento, e é o que separa os dois textos no app; sem
 * ele, o evento caiu com a exclusão da conta.
 */
export const eventCancelledNotification = (notice: EventCancelledNotice, cancelledBy?: 'organizer') => ({
  type: 'eventCancelled',
  eventId: notice.eventId,
  eventTitle: notice.eventTitle,
  sport: notice.sport,
  creatorId: notice.creatorId,
  endedAutomatically: false,
  ...(cancelledBy === undefined ? {} : { cancelledBy }),
  ...(notice.reason === null ? {} : { reason: notice.reason }),
  createdAt: Timestamp.now(),
  readAt: null,
  completedAt: null,
  expiresAt: notificationExpiresAt(),
});

/** Rascunho de uma notificação `eventEnded` para um participante. */
export interface EventEndedNotificationDraft {
  readonly uid: string;
  readonly id: string;
  readonly eventId: string;
  readonly eventTitle: string;
  readonly sport: string;
  readonly creatorId: string;
  readonly endedAutomatically: boolean;
  /**
   * O criador que encerrou à mão já foi direto avaliar: a notificação dele
   * nasce lida. No encerramento automático ela nasce não lida, e é ela que
   * dispara o aviso único no app (D5).
   */
  readonly readOnCreate: boolean;
}

const hasValue = (value: unknown) => value !== undefined && value !== null;

/**
 * Uma notificação por participante quando o evento passa de "sem
 * `endedAt`" para "com `endedAt`". Qualquer outra atualização (join,
 * `ratedBy`, edição) não cria nada.
 */
export function planEventEndedNotifications(
  eventId: string,
  before: Record<string, unknown> | undefined,
  after: Record<string, unknown> | undefined,
): EventEndedNotificationDraft[] {
  if (after === undefined || hasValue(before?.endedAt) || !hasValue(after.endedAt)) return [];

  const creatorId = creatorIdOf(after);
  const endedAutomatically = after.endedAutomatically === true;
  return participantIdsOf(after).map((uid) => ({
    uid,
    id: eventEndedNotificationId(eventId),
    eventId,
    eventTitle: typeof after.title === 'string' ? after.title : '',
    sport: typeof after.sport === 'string' ? after.sport : '',
    creatorId,
    endedAutomatically,
    readOnCreate: uid === creatorId && !endedAutomatically,
  }));
}

export interface NotificationsGateway {
  /** Cria a notificação; devolve `false` se ela já existia (reentrega). */
  createIfAbsent(draft: EventEndedNotificationDraft): Promise<boolean>;
}

export function createOnEventEndedHandler(gateway: NotificationsGateway) {
  return async (
    eventId: string,
    before: Record<string, unknown> | undefined,
    after: Record<string, unknown> | undefined,
  ): Promise<number> => {
    const drafts = planEventEndedNotifications(eventId, before, after);
    const created = await mapInParallel(drafts, (draft) => gateway.createIfAbsent(draft));
    return created.filter(Boolean).length;
  };
}

export function createFirestoreNotificationsGateway(): NotificationsGateway {
  const firestore = getFirestore();
  return {
    // Criar, e nunca `set`: numa reentrega, o `set` zeraria o `readAt` de
    // quem já leu.
    createIfAbsent: (draft) =>
      createIfAbsent(firestore.collection('users').doc(draft.uid).collection('notifications').doc(draft.id), {
        type: 'eventEnded',
        eventId: draft.eventId,
        eventTitle: draft.eventTitle,
        sport: draft.sport,
        creatorId: draft.creatorId,
        endedAutomatically: draft.endedAutomatically,
        createdAt: FieldValue.serverTimestamp(),
        readAt: draft.readOnCreate ? FieldValue.serverTimestamp() : null,
        completedAt: null,
        // Apagada pela política de TTL depois de 90 dias (retention.ts).
        expiresAt: notificationExpiresAt(),
      }),
  };
}

// Cobre o encerramento manual (criador) e o automático (Function) pelo mesmo
// caminho: os dois gravam `endedAt`. Região nas próprias opções, como as
// demais Functions do codebase.
export const onEventEnded = onDocumentUpdated(
  { document: 'events/{eventId}', region: administrativeFunctionsRegion },
  async (event) => {
    const change = event.data;
    if (change === undefined) return;
    await createOnEventEndedHandler(createFirestoreNotificationsGateway())(
      event.params.eventId,
      change.before.data(),
      change.after.data(),
    );
  },
);
