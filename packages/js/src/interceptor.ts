/**
 * Hooks `fetch` and rewrites requests to the gateway when it is reachable.
 * Reachability comes from an injectable probe; fail-open policy from config.
 */

import type { DeviceMetadata, TrafioConfig } from './config.js';
import { isGatewayUrl, rewriteToGateway } from './rewrite.js';
import type { GatewayProbe } from './transport.js';

export interface FetchInterceptorDeps {
  config: TrafioConfig;
  probe: GatewayProbe;
  fetchImpl?: typeof fetch;
}

const DEVICE_HEADERS: Record<keyof Required<DeviceMetadata>, string> = {
  deviceId: 'X-Trafio-Device-Id',
  deviceName: 'X-Trafio-Device-Name',
  os: 'X-Trafio-Os',
  appVersion: 'X-Trafio-App-Version',
};

/**
 * Installs a global fetch wrapper. Returns uninstall().
 * Relative URLs and non-http(s) schemes are left untouched.
 */
export function installFetchInterceptor(deps: FetchInterceptorDeps): () => void {
  const original = deps.fetchImpl ?? globalThis.fetch.bind(globalThis);
  const { config, probe } = deps;

  const wrapped: typeof fetch = async (input, init) => {
    if (!config.enabled) {
      return original(input, init);
    }

    const originalUrl = requestUrl(input);
    if (!shouldRewrite(originalUrl, config)) {
      return original(input, init);
    }

    const reachable = await probe.isReachable();
    if (!reachable) {
      if (config.failOpen) {
        return original(input, init);
      }
      throw new Error(
        `Trafio gateway unreachable at ${config.host}:${config.port}`,
      );
    }

    const gatewayUrl = rewriteToGateway(originalUrl, {
      host: config.host,
      port: config.port,
    });

    if (input instanceof Request) {
      if (typeof self !== 'undefined' && (input.body || init?.body != null)) {
        const request = new Request(input, init);
        applyDeviceHeaders(request.headers, config.device);
        return original(gatewayUrl, await browserUpload(request));
      }

      // `fetch(url, init)` would drop the Request's method, body and headers.
      // Copy it onto the gateway URL instead, then let a caller-supplied
      // `init` keep its documented override semantics.
      const rewritten = new Request(gatewayUrl, input);
      applyDeviceHeaders(rewritten.headers, config.device);
      const nextInit = init?.headers
        ? mergeDeviceHeaders(init, config.device)
        : init;
      return original(rewritten, nextInit);
    }

    const nextInit = mergeDeviceHeaders(init, config.device);
    return original(gatewayUrl, nextInit);
  };

  globalThis.fetch = wrapped;
  return () => {
    globalThis.fetch = original;
  };
}

// Passing a Request as RequestInit exposes its body as a ReadableStream.
// Chromium refuses streaming uploads to the gateway over HTTP/1.1. Buffer
// the effective browser body, including binary data and multipart boundaries.
async function browserUpload(request: Request): Promise<RequestInit> {
  const { method, headers, credentials, cache, mode, redirect, referrer,
    referrerPolicy, integrity, keepalive, signal } = request;
  signal.throwIfAborted();
  const stream = request.body?.pipeThrough(new TransformStream(), { signal });
  const body = stream ? await new Response(stream).arrayBuffer() : null;
  return { method, headers, credentials, cache, mode, redirect, referrer,
    referrerPolicy, integrity, keepalive, signal, body };
}

function requestUrl(input: RequestInfo | URL): string {
  if (typeof input === 'string') return input;
  if (input instanceof URL) return input.href;
  return input.url;
}

function shouldRewrite(url: string, config: TrafioConfig): boolean {
  if (isGatewayUrl(url, { host: config.host, port: config.port })) {
    return false;
  }
  try {
    const u = new URL(url);
    return u.protocol === 'http:' || u.protocol === 'https:';
  } catch {
    // Relative URL — leave to the host app / browser.
    return false;
  }
}

function applyDeviceHeaders(
  headers: Headers,
  device: DeviceMetadata | undefined,
): void {
  if (!device) return;
  for (const [key, headerName] of Object.entries(DEVICE_HEADERS) as [
    keyof DeviceMetadata,
    string,
  ][]) {
    const value = device[key];
    if (value) headers.set(headerName, value);
  }
}

function mergeDeviceHeaders(
  init: RequestInit | undefined,
  device: DeviceMetadata | undefined,
): RequestInit | undefined {
  if (!device) return init;
  const headers = new Headers(init?.headers);
  applyDeviceHeaders(headers, device);
  return { ...init, headers };
}
