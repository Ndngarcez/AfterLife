import { test } from 'node:test';
import assert from 'node:assert/strict';
import { DEMO_MEMORIES } from '../src/app/demo-memories.ts';

test('individual memories match the list through API and proxy', async () => {
  for (const origin of ['http://127.0.0.1:5080', 'http://127.0.0.1:4200']) {
    for (const memory of DEMO_MEMORIES) {
      const response = await fetch(`${origin}/api/demo/memories/${memory.id}`, { signal: AbortSignal.timeout(5000) });
      assert.equal(response.status, 200);
      assert.deepEqual(await response.json(), memory);
    }
  }
});

test('unknown memory identifiers return a structured 404', async () => {
  for (const origin of ['http://127.0.0.1:5080', 'http://127.0.0.1:4200']) {
    for (const id of [-1, 0, 999999]) {
      const response = await fetch(`${origin}/api/demo/memories/${id}`, { signal: AbortSignal.timeout(5000) });
      assert.equal(response.status, 404);
      assert.match(response.headers.get('content-type'), /application\/problem\+json/);
      const problem = await response.json();
      assert.equal(problem.status, 404);
      assert.equal(problem.title, 'Memória de exemplo não encontrada');
      assert.equal('paragraphs' in problem, false);
    }
  }
});

test('API and Angular proxy return the expected fictional memories', async () => {
  for (const origin of ['http://127.0.0.1:5080', 'http://127.0.0.1:4200']) {
    const response = await fetch(`${origin}/api/demo/memories`, { signal: AbortSignal.timeout(5000) });
    assert.equal(response.status, 200, origin);
    assert.match(response.headers.get('content-type'), /application\/json/);
    assert.deepEqual(await response.json(), DEMO_MEMORIES);
  }
});

test('health endpoint remains compatible', async () => {
  for (const path of ['/health', '/api/health']) {
    const response = await fetch(`http://127.0.0.1:5080${path}`, { signal: AbortSignal.timeout(5000) });
    assert.equal(response.status, 200);
    assert.deepEqual(await response.json(), { status: 'ok', service: 'AfterLife.Api' });
  }
});
