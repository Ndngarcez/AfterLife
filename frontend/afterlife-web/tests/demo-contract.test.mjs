import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { DEMO_MEMORIES } from '../src/app/demo-memories.ts';
import { isDemoMemoryList } from '../src/app/demo-contract.ts';

test('local and API fixtures remain identical', async () => {
  const api = JSON.parse(await readFile(new URL('../../../backend/AfterLife.Api/Data/demo-memories.json', import.meta.url), 'utf8'));
  assert.deepEqual(api, DEMO_MEMORIES);
  assert.equal(isDemoMemoryList(api), true);
});

test('accepts an empty result without inventing memories', () => {
  assert.equal(isDemoMemoryList([]), true);
});

test('rejects malformed envelopes and duplicate identifiers', () => {
  for (const value of [null, {}, 'html', [null], [DEMO_MEMORIES[0], DEMO_MEMORIES[0]]]) {
    assert.equal(isDemoMemoryList(value), false);
  }
});

test('rejects invalid fields before rendering or filtering', () => {
  for (const change of [
    { id: 0 }, { id: 1.5 }, { id: '1' }, { narratorId: 'unknown' },
    { category: 'unknown' }, { year: 'yesterday' }, { title: null },
    { text: {} }, { person: 7 }, { narrator: null },
    { paragraphs: null }, { paragraphs: [42] },
  ]) {
    assert.equal(isDemoMemoryList([{ ...DEMO_MEMORIES[0], ...change }]), false, JSON.stringify(change));
  }
});
