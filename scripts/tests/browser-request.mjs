// Run after building the JS SDK. Exercise Chromium's real HTTP/1.1 upload path.
import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { once } from 'node:events';
import { chromium } from 'playwright';

const gateway = createServer(async (req, res) => {
  if (req.url === '/') return res.end('<!doctype html>');
  if (/^\/[a-z]+\.js$/.test(req.url)) {
    res.setHeader('Content-Type', 'text/javascript');
    return res.end(await readFile(new URL('../../packages/js/dist' + req.url, import.meta.url)));
  }
  if (req.url === '/__trafio/v1/health') return res.writeHead(204).end();
  const chunks = [];
  for await (const chunk of req) chunks.push(chunk);
  res.end(JSON.stringify([req.url, req.method, req.headers['x-test'], [...Buffer.concat(chunks)]]));
});
const browser = await chromium.launch({channel: process.env.CHROME_CHANNEL || undefined});
try {
  gateway.listen(0, '127.0.0.1');
  await once(gateway, 'listening');
  const page = await browser.newPage();
  await page.goto('http://127.0.0.1:' + gateway.address().port);
  const result = await page.evaluate(async () => {
    const { Trafio } = await import('/index.js');
    Trafio.install({enabled: true, port: Number(location.port), failOpen: false});
    const request = new Request('https://example.test/items', {
      method: 'POST', headers: {'X-Test': 'original'}, body: new Uint8Array([0, 255, 42]),
    });
    return (await fetch(request)).json();
  });
  assert.deepEqual(result, ['/https://example.test/items', 'POST', 'original', [0, 255, 42]]);
} finally {
  await browser.close();
  gateway.close();
}
