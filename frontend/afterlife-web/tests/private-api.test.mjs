import test from 'node:test';
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { mkdtemp, rm, readFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { resolve, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { randomUUID } from 'node:crypto';
import { DatabaseSync } from 'node:sqlite';

const api = fileURLToPath(new URL('../../../backend/AfterLife.Api/', import.meta.url));
const origin = 'http://127.0.0.1:5081';

test('private messages: identity, CSRF, isolation, concurrency and persistence', { timeout: 90000 }, async t => {
  const directory = await mkdtemp(join(tmpdir(), 'afterlife-private-test-'));
  let process;
  let logs = '';
  async function start() {
    let occupied = false;
    try { await fetch(`${origin}/api/health`, { signal: AbortSignal.timeout(1000) }); occupied = true; } catch {}
    if (occupied) throw new Error('Port 5081 is already occupied; refusing to test an existing server.');
    process = spawn('dotnet', [resolve(api, 'bin/Release/net10.0/AfterLife.Api.dll')], {
      cwd: api,
      env: { ...globalThis.process.env, ASPNETCORE_ENVIRONMENT: 'Development', ASPNETCORE_URLS: origin, AFTERLIFE_DATA_DIR: directory, Logging__LogLevel__Default: 'Warning' },
      stdio: ['ignore', 'pipe', 'pipe'], windowsHide: true,
    });
    process.stdout.on('data', chunk => { logs += chunk; });
    process.stderr.on('data', chunk => { logs += chunk; });
    for (let count = 0; count < 60; count++) {
      if (process.exitCode !== null) throw new Error(`Test API exited: ${logs}`);
      try { if ((await fetch(`${origin}/api/health`)).ok) return; } catch {}
      await new Promise(resolve => setTimeout(resolve, 200));
    }
    throw new Error('Test API did not start');
  }
  async function stop() {
    if (process && process.exitCode === null) { const exited = once(process, 'exit'); process.kill(); await exited; }
  }
  function client() {
    const cookies = new Map();
    let token = '';
    return {
      async request(path, method = 'GET', body, csrf = true) {
        const headers = { Cookie: [...cookies].map(([key, value]) => `${key}=${value}`).join('; ') };
        if (body !== undefined) headers['Content-Type'] = 'application/json';
        if (csrf) headers['X-CSRF-TOKEN'] = token;
        const response = await fetch(`${origin}/api/private${path}`, { method, headers, body: body === undefined ? undefined : JSON.stringify(body), redirect: 'manual' });
        for (const cookie of response.headers.getSetCookie()) {
          const pair = cookie.split(';')[0], separator = pair.indexOf('=');
          cookies.set(pair.slice(0, separator), pair.slice(separator + 1));
        }
        return response;
      },
      async session() { const response = await this.request('/session'); assert.equal(response.status, 200); const data = await response.json(); token = data.requestToken; return data; },
      async login(credentials) { await this.session(); assert.equal((await this.request('/login', 'POST', credentials)).status, 200); await this.session(); },
    };
  }
  const alice = client(), bob = client(), anonymous = client();
  const password = `A9-${randomUUID()}`;
  const aliceCredentials = { username: 'test.alice', password };
  const bobCredentials = { username: 'test.bob', password };
  let revision;
  let storyRevision;
  try {
    await start();
    await t.test('anonymous access is denied and CSRF is required even for registration', async () => {
      assert.equal((await anonymous.request('/message')).status, 401);
      assert.equal((await anonymous.request('/register', 'POST', aliceCredentials, false)).status, 400);
      await anonymous.session();
      assert.equal((await anonymous.request('/message', 'PUT', { title: 'No', body: 'No', revision: null })).status, 401);
    });
    await t.test('register and login with Identity; duplicate and weak credentials rejected', async () => {
      await alice.session(); await bob.session();
      assert.equal((await alice.request('/register', 'POST', { ...aliceCredentials, password: 'short' })).status, 400);
      assert.equal((await alice.request('/register', 'POST', aliceCredentials)).status, 200);
      assert.equal((await bob.request('/register', 'POST', { ...aliceCredentials, username: 'TEST.ALICE' })).status, 400);
      assert.equal((await bob.request('/register', 'POST', bobCredentials)).status, 200);
      await alice.login(aliceCredentials); await bob.login(bobCredentials);
    });
    await t.test('save private text; reject empty, oversized and forged-owner data', async () => {
      for (const body of [ { title: '', body: 'text', revision: null }, { title: 'Title', body: 'x'.repeat(10001), revision: null }, { title: 'Title', body: 'text', revision: null, userId: 'other' } ])
        assert.equal((await alice.request('/message', 'PUT', body)).status, 400);
      assert.equal((await alice.request('/message', 'PUT', { title: 'Title', body: 'text', revision: null }, false)).status, 400);
      const response = await alice.request('/message', 'PUT', { title: 'Private title', body: 'PRIVATE_SENTINEL_STORY_729', revision: null });
      assert.equal(response.status, 200); revision = (await response.json()).revision;
      const read = await alice.request('/message');
      assert.equal(read.headers.get('cache-control'), 'no-store');
      assert.equal((await read.json()).message.body, 'PRIVATE_SENTINEL_STORY_729');
    });
    await t.test('other account cannot read or overwrite the first account', async () => {
      assert.equal((await (await bob.request('/message')).json()).message, null);
      assert.equal((await bob.request('/message', 'PUT', { title: 'Intrusion', body: 'No', revision })).status, 409);
      assert.equal((await bob.request('/message', 'PUT', { title: 'Bob', body: 'Bob text', revision: null })).status, 200);
      assert.equal((await (await alice.request('/message')).json()).message.body, 'PRIVATE_SENTINEL_STORY_729');
    });
    await t.test('concurrent updates allow only one version and retain the saved content', async () => {
      const results = await Promise.all(['One', 'Two'].map(title => alice.request('/message', 'PUT', { title, body: 'PRIVATE_SENTINEL_STORY_729', revision })));
      assert.deepEqual(results.map(r => r.status).sort(), [200, 409]);
      const current = (await (await alice.request('/message')).json()).message;
      revision = current.revision;
      assert.ok(['One', 'Two'].includes(current.title));
    });
    await t.test('additive upgrade preserves old accounts and messages', async () => {
      await stop();
      const db = new DatabaseSync(join(directory, 'afterlife.db'));
      // Only this test's empty table is removed to reproduce the pre-story schema.
      db.exec('DROP TABLE LifeStories'); db.close();
      await start(); await alice.login(aliceCredentials); await bob.login(bobCredentials);
      assert.equal((await (await alice.request('/message')).json()).message.revision, revision);
      assert.equal((await (await alice.request('/story')).json()).message, null);
    });
    await t.test('life story has independent storage, authorization, CSRF and validation', async () => {
      assert.equal((await anonymous.request('/story')).status, 401);
      const draft = { title: 'My story', body: 'PRIVATE_LIFE_STORY_421', revision: null };
      assert.equal((await alice.request('/story', 'PUT', draft, false)).status, 400);
      assert.equal((await alice.request('/story', 'PUT', { ...draft, userId: 'test.bob' })).status, 400);
      assert.equal((await alice.request('/story', 'PUT', { ...draft, body: '' })).status, 400);
      assert.equal((await alice.request('/story', 'PUT', { ...draft, body: 'x'.repeat(10001) })).status, 400);
      const response = await alice.request('/story', 'PUT', draft);
      assert.equal(response.status, 200); storyRevision = (await response.json()).revision;
      const story = await alice.request('/story');
      assert.equal(story.headers.get('cache-control'), 'no-store');
      assert.equal((await story.json()).message.body, draft.body);
      assert.equal((await (await bob.request('/story')).json()).message, null);
      assert.equal((await bob.request('/story', 'PUT', { ...draft, revision: storyRevision })).status, 409);
      assert.equal((await alice.request('/story', 'PUT', draft)).status, 409);
      assert.equal((await (await alice.request('/message')).json()).message.revision, revision);
    });
    await t.test('logout removes access and repeated wrong passwords lock the account', async () => {
      assert.equal((await bob.request('/logout', 'POST', {})).status, 200);
      assert.equal((await bob.request('/message')).status, 401);
      await bob.session();
      for (let i = 0; i < 5; i++) assert.equal((await bob.request('/login', 'POST', { ...bobCredentials, password: 'WrongPassword123' })).status, 401);
      assert.equal((await bob.request('/login', 'POST', bobCredentials)).status, 401);
    });
    await t.test('saved content survives an API restart and is not stored as plain text', async () => {
      await stop();
      const bytes = await readFile(join(directory, 'afterlife.db'));
      assert.equal(bytes.includes(Buffer.from('PRIVATE_SENTINEL_STORY_729')), false);
      assert.equal(bytes.includes(Buffer.from(password)), false);
      assert.equal(bytes.includes(Buffer.from('PRIVATE_LIFE_STORY_421')), false);
      await start(); await alice.login(aliceCredentials);
      const message = (await (await alice.request('/message')).json()).message;
      assert.equal(message.body, 'PRIVATE_SENTINEL_STORY_729'); assert.equal(message.revision, revision);
      const story = (await (await alice.request('/story')).json()).message;
      assert.equal(story.body, 'PRIVATE_LIFE_STORY_421'); assert.equal(story.revision, storyRevision);
    });
  } finally { await stop(); await rm(directory, { recursive: true, force: true }); }
});
