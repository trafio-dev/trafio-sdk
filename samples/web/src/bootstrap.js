/**
 * Trafio integration bootstrap (debug builds).
 * See ../../../docs/integration.md.
 */
import { Trafio } from 'trafio-sdk';

const isDev = import.meta.env.DEV;

export function initTrafio() {
  if (!isDev) return;
  Trafio.install({
    enabled: true,
    device: {
      deviceId: 'web-demo-1',
      deviceName: 'web-demo',
      os: 'web',
      appVersion: '0.1.0',
    },
  });
}

export function isTrafioEnabled() {
  return isDev;
}

initTrafio();
