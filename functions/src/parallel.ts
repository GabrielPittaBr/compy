/** Quantas tarefas rodam juntas: cabe numa conexão do Firestore, com folga. */
export const maxAtOnce = 20;

/**
 * Faz `task` para cada item, várias ao mesmo tempo, e devolve os resultados na
 * ordem dos itens.
 *
 * A falha de um item não segura os outros: todos são tentados e, no fim, a
 * primeira falha é lançada, para ir ao log e o `retry` do gatilho repetir. Por
 * isso a tarefa precisa aguentar rodar de novo sobre o que já foi feito.
 */
export async function mapInParallel<T, R>(items: Iterable<T>, task: (item: T) => Promise<R>): Promise<R[]> {
  const queue = [...items];
  const results = new Array<R>(queue.length);
  const failures: unknown[] = [];
  let next = 0;
  const takeFromQueue = async () => {
    while (next < queue.length) {
      const index = next++;
      try {
        results[index] = await task(queue[index]);
      } catch (error) {
        failures.push(error);
      }
    }
  };
  await Promise.all(Array.from({ length: Math.min(maxAtOnce, queue.length) }, takeFromQueue));
  if (failures.length > 0) throw failures[0];
  return results;
}
