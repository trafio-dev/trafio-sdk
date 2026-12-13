import { afterEach, describe, expect, it } from 'vitest';
import { Trafio } from './trafio.js';

describe('Trafio façade', () => {
  afterEach(() => {
    Trafio.uninstall();
  });

  it('install/uninstall toggles isActive', () => {
    expect(Trafio.isActive()).toBe(false);
    Trafio.install({ enabled: true });
    expect(Trafio.isActive()).toBe(true);
    Trafio.uninstall();
    expect(Trafio.isActive()).toBe(false);
  });

  it('requires enabled', () => {
    // @ts-expect-error enabled is required
    expect(() => Trafio.install({})).toThrow(/enabled is required/);
    expect(Trafio.isActive()).toBe(false);
  });

  it('enabled:false leaves interceptor inactive', () => {
    Trafio.install({ enabled: false });
    expect(Trafio.isActive()).toBe(false);
  });

  // A disabled adapter must not clear an installation a release build may
  // still be sharing (the Kotlin adapter documents the same contract).
  it('enabled:false does not tear down an active install', () => {
    Trafio.install({ enabled: true });
    expect(Trafio.isActive()).toBe(true);

    Trafio.install({ enabled: false });
    expect(Trafio.isActive()).toBe(true);
  });

  it('an invalid config throws before touching an active install', () => {
    Trafio.install({ enabled: true });
    expect(() => Trafio.install({ host: '   ', enabled: true })).toThrow(
      /host must not be blank/,
    );
    expect(Trafio.isActive()).toBe(true);
  });

  it('log is a no-op when not installed', () => {
    expect(() => Trafio.log('x')).not.toThrow();
  });
});
