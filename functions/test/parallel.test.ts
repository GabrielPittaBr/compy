import assert from 'node:assert/strict';
import test from 'node:test';

import { mapInParallel, maxAtOnce } from '../src/parallel.js';

const esperar = () => new Promise((pronto) => setTimeout(pronto, 1));

test('devolve os resultados na ordem dos itens, mesmo que terminem fora dela', async () => {
  const resultados = await mapInParallel([3, 1, 2], async (n) => {
    for (let i = 0; i < n; i++) await esperar();
    return n * 10;
  });
  assert.deepEqual(resultados, [30, 10, 20]);
  assert.deepEqual(await mapInParallel([], async () => 1), []);
});

test('faz várias tarefas juntas, sem passar do teto', async () => {
  let rodando = 0;
  let pico = 0;
  const itens = Array.from({ length: maxAtOnce * 2 + 5 }, (_, i) => i);
  const resultados = await mapInParallel(itens, async (i) => {
    pico = Math.max(pico, ++rodando);
    await esperar();
    rodando--;
    return i;
  });
  assert.equal(pico, maxAtOnce);
  assert.deepEqual(resultados, itens);
});

test('a falha de um item não segura os outros, e é lançada no fim', async () => {
  const feitos: string[] = [];
  await assert.rejects(
    mapInParallel(['a', 'quebra', 'b', 'c'], async (item) => {
      if (item === 'quebra') throw new Error('unavailable');
      await esperar();
      feitos.push(item);
    }),
    /unavailable/,
  );
  assert.deepEqual(feitos, ['a', 'b', 'c']);
});
