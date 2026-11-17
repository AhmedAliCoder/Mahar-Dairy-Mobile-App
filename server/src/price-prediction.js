import { execFileSync, spawn } from 'node:child_process';
import { createConnection } from 'node:net';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const sourceModelDirectory = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '../../ai trained model',
);
const predictorScript = path.resolve(sourceModelDirectory, 'predict_price.py');
const defaultServiceUrl = 'http://127.0.0.1:8765/predict';
const serviceStartupTimeoutMs = 60_000;

export class PricePredictionError extends Error {
  constructor(message, { code = 'MODEL_UNAVAILABLE' } = {}) {
    super(message);
    this.name = 'PricePredictionError';
    this.code = code;
  }
}

function configuredServiceUrl() {
  return process.env.AI_SERVICE_URL?.trim() || defaultServiceUrl;
}

function resolvePythonExecutable(python) {
  if (process.platform !== 'win32') return python;
  try {
    const executable = execFileSync(
      python,
      ['-c', 'import sys; print(sys.executable)'],
      { encoding: 'utf8', windowsHide: true },
    ).trim();
    if (executable) return executable;
  } catch (error) {
    throw new Error(`Unable to resolve the AI Python executable: ${error.message}`);
  }
  throw new Error('Unable to resolve the AI Python executable.');
}

function serviceUrls(serviceUrl) {
  const endpoint = new URL(serviceUrl);
  if (!['http:', 'https:'].includes(endpoint.protocol)) {
    throw new Error('AI_SERVICE_URL must use HTTP or HTTPS.');
  }
  const health = new URL('/health', endpoint);
  return { endpoint, health };
}

function isLoopback(hostname) {
  return hostname === 'localhost' ||
    hostname === '127.0.0.1';
}

async function isHealthy(url, fetchImpl) {
  try {
    const response = await fetchImpl(url, {
      signal: AbortSignal.timeout(1_000),
    });
    if (!response.ok) return false;
    const body = await response.json();
    return body.status === 'ok' &&
      typeof body.modelVersion === 'string' &&
      body.modelVersion.length > 0;
  } catch {
    return false;
  }
}

function hasListener(host, port) {
  return new Promise((resolve) => {
    const socket = createConnection({ host, port });
    let settled = false;
    const finish = (listening) => {
      if (settled) return;
      settled = true;
      socket.destroy();
      resolve(listening);
    };
    socket.once('connect', () => finish(true));
    socket.once('error', (error) => finish(error.code !== 'ECONNREFUSED'));
    socket.setTimeout(1_000, () => finish(true));
  });
}

function delay(milliseconds) {
  return new Promise((resolve) => setTimeout(resolve, milliseconds));
}

async function stopChild(child) {
  if (child.exitCode !== null || child.signalCode !== null) return;
  const closed = new Promise((resolve) => child.once('close', resolve));
  child.kill();
  await Promise.race([closed, delay(5_000)]);
  if (child.exitCode === null && child.signalCode === null) child.kill('SIGKILL');
}

export async function startPricePredictionService({
  serviceUrl = configuredServiceUrl(),
  python = process.env.AI_PYTHON_EXECUTABLE ||
    (process.platform === 'win32' ? 'python' : 'python3'),
  spawnProcess = spawn,
  fetchImpl = fetch,
  startupTimeoutMs = serviceStartupTimeoutMs,
} = {}) {
  const { endpoint, health } = serviceUrls(serviceUrl);
  if (await isHealthy(health, fetchImpl)) {
    console.info('AI price prediction service is ready:', {
      serviceUrl: endpoint.origin,
      managedLocally: false,
    });
    return async () => {};
  }

  if (!isLoopback(endpoint.hostname)) {
    throw new Error(`AI price prediction service is not ready at ${health}.`);
  }
  if (endpoint.protocol !== 'http:') {
    throw new Error('A locally managed AI_SERVICE_URL must use HTTP.');
  }
  const serviceHost = endpoint.hostname === 'localhost'
    ? '127.0.0.1'
    : endpoint.hostname;
  const servicePort = Number(endpoint.port || 80);
  if (await hasListener(serviceHost, servicePort)) {
    const readyDeadline = Date.now() + startupTimeoutMs;
    while (Date.now() < readyDeadline) {
      if (await isHealthy(health, fetchImpl)) {
        console.info('AI price prediction service is ready:', {
          serviceUrl: endpoint.origin,
          managedLocally: false,
        });
        return async () => {};
      }
      await delay(250);
    }
    throw new Error(
      `An unresponsive service already occupies ${serviceHost}:${servicePort}.`,
    );
  }

  let child;
  try {
    child = spawnProcess(
      resolvePythonExecutable(python),
      [
        predictorScript,
        '--serve',
        '--host',
        serviceHost,
        '--port',
        String(servicePort),
      ],
      {
        cwd: sourceModelDirectory,
        windowsHide: true,
        env: process.env,
        stdio: ['ignore', 'pipe', 'pipe'],
      },
    );
  } catch (error) {
    throw new Error(`Unable to start the AI price prediction service: ${error.message}`);
  }

  let startupError;
  child.on('error', (error) => {
    startupError = error;
  });
  child.stdout.setEncoding('utf8');
  child.stdout.on('data', (chunk) => {
    console.info('AI price prediction service:', chunk.trim());
  });
  child.stderr.setEncoding('utf8');
  child.stderr.on('data', (chunk) => {
    console.info('AI price prediction service:', chunk.trim());
  });

  const startupDeadline = Date.now() + startupTimeoutMs;
  while (Date.now() < startupDeadline) {
    if (await isHealthy(health, fetchImpl)) {
      console.info('AI price prediction service started:', {
        serviceUrl: endpoint.origin,
        modelReady: true,
      });
      return () => stopChild(child);
    }
    if (startupError) {
      throw new Error(`AI price prediction service failed to start: ${startupError.message}`);
    }
    if (child.exitCode !== null || child.signalCode !== null) {
      throw new Error(
        `AI price prediction service exited before becoming ready ` +
        `(code ${child.exitCode ?? 'none'}, signal ${child.signalCode ?? 'none'}).`,
      );
    }
    await delay(250);
  }

  await stopChild(child);
  throw new Error(
    `AI price prediction service did not become ready within ${startupTimeoutMs}ms.`,
  );
}

export function createPricePredictor({
  serviceUrl = configuredServiceUrl(),
  fetchImpl = fetch,
  timeoutMs = 15_000,
} = {}) {
  return async (input) => {
    const startedAt = Date.now();
    console.info('Forwarding animal price prediction to Python:', {
      requestId: input.requestId || 'unspecified',
      serviceOrigin: new URL(serviceUrl).origin,
    });

    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), timeoutMs);
    let response;
    let result;
    try {
      response = await fetchImpl(serviceUrl, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(input),
        signal: controller.signal,
      });
      result = await response.json();
    } catch (error) {
      const timedOut = controller.signal.aborted;
      if (timedOut) {
        console.error('Python price prediction request timed out:', {
          requestId: input.requestId || 'unspecified',
          durationMs: Date.now() - startedAt,
        });
        throw new PricePredictionError('AI price prediction timed out.', {
          code: 'MODEL_TIMEOUT',
        });
      }
      if (response) {
        console.error('Python price prediction returned invalid JSON:', {
          requestId: input.requestId || 'unspecified',
          status: response.status,
          error: error.message,
        });
        throw new PricePredictionError('AI model returned an invalid response.');
      }
      console.error('Python price prediction request failed:', {
        requestId: input.requestId || 'unspecified',
        durationMs: Date.now() - startedAt,
        error: error.message,
      });
      throw new PricePredictionError('AI price prediction service is unavailable.');
    } finally {
      clearTimeout(timeout);
    }

    if (!result || typeof result !== 'object' || Array.isArray(result)) {
      throw new PricePredictionError('AI model returned an invalid response.');
    }
    if (!response.ok || result.error) {
      const invalidInput = result.code === 'invalid_input';
      console.error('Python price prediction service returned an error:', {
        requestId: input.requestId || 'unspecified',
        status: response.status,
        code: result.code,
        error: result.error,
      });
      throw new PricePredictionError(
        result.error || 'AI price prediction is unavailable.',
        { code: invalidInput ? 'MODEL_INPUT_ERROR' : 'MODEL_UNAVAILABLE' },
      );
    }
    if (input.requestId && result.requestId !== input.requestId) {
      throw new PricePredictionError('AI model returned a mismatched request identifier.');
    }
    if (
      typeof result.predictedPrice !== 'number' ||
      !Number.isFinite(result.predictedPrice) ||
      result.predictedPrice <= 0 ||
      typeof result.modelVersion !== 'string' ||
      !result.modelVersion
    ) {
      throw new PricePredictionError('AI model returned an invalid price.');
    }

    console.info('Python price prediction completed:', {
      requestId: result.requestId || 'unspecified',
      durationMs: Date.now() - startedAt,
      modelVersion: result.modelVersion,
      predictedPrice: result.predictedPrice,
    });
    return result;
  };
}

export const predictAnimalPrice = createPricePredictor();

export function createHealthPredictor({
  serviceUrl = configuredServiceUrl(),
  fetchImpl = fetch,
  timeoutMs = 15_000,
} = {}) {
  const predictor = createPricePredictor({ serviceUrl, fetchImpl, timeoutMs });
  return async (input) => {
    const result = await predictor(input);
    if (
      typeof result.predictedHealth !== 'string' ||
      !result.predictedHealth.trim() ||
      (result.confidence !== null &&
        (!Number.isFinite(result.confidence) || result.confidence < 0 || result.confidence > 1))
    ) {
      throw new PricePredictionError('AI model returned an invalid health prediction.');
    }
    return result;
  };
}

export const predictAnimalHealth = createHealthPredictor();
