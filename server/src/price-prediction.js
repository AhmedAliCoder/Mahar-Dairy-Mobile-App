import { spawn } from 'node:child_process';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const sourceModelDirectory = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '../../ai trained model',
);
const predictorScript = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '../../ai trained model/predict_price.py',
);

export class PricePredictionError extends Error {
  constructor(message, { code = 'MODEL_UNAVAILABLE' } = {}) {
    super(message);
    this.name = 'PricePredictionError';
    this.code = code;
  }
}

export function createPricePredictor({
  python = process.env.AI_PYTHON_EXECUTABLE ||
    (process.platform === 'win32' ? 'python' : 'python3'),
  spawnProcess = spawn,
  timeoutMs = 45000,
} = {}) {
  return (input) => new Promise((resolve, reject) => {
    let child;
    try {
      child = spawnProcess(
        python,
        [predictorScript],
        {
          cwd: sourceModelDirectory,
          windowsHide: true,
          env: process.env,
        },
      );
    } catch (error) {
      reject(new PricePredictionError('AI price prediction is unavailable.'));
      return;
    }

    let stdout = '';
    let stderr = '';
    let settled = false;
    const finish = (callback, value) => {
      if (settled) return;
      settled = true;
      clearTimeout(timeout);
      callback(value);
    };
    const timeout = setTimeout(() => {
      child.kill();
      finish(reject, new PricePredictionError('AI price prediction timed out.'));
    }, timeoutMs);

    child.on('error', () => {
      finish(reject, new PricePredictionError('AI price prediction is unavailable.'));
    });
    child.stdout.setEncoding('utf8');
    child.stdout.on('data', (chunk) => {
      stdout += chunk;
      if (stdout.length > 64 * 1024) {
        child.kill();
        finish(reject, new PricePredictionError('AI model returned an invalid response.'));
      }
    });
    child.stderr.setEncoding('utf8');
    child.stderr.on('data', (chunk) => {
      stderr += chunk;
    });
    child.on('close', (exitCode) => {
      if (settled) return;
      let result;
      try {
        result = JSON.parse(stdout);
      } catch {
        console.error('Animal price model returned invalid JSON:', stderr);
        finish(reject, new PricePredictionError('AI price prediction is unavailable.'));
        return;
      }
      if (exitCode !== 0 || result.error) {
        if (result.code !== 'invalid_input') {
          console.error(
            'Animal price prediction process failed:',
            stderr.trim() || result.error || `exit code ${exitCode}`,
          );
        }
        finish(
          reject,
          new PricePredictionError(
            result.error || 'AI price prediction is unavailable.',
            { code: result.code === 'invalid_input' ? 'MODEL_INPUT_ERROR' : 'MODEL_UNAVAILABLE' },
          ),
        );
        return;
      }
      if (input.requestId && result.requestId !== input.requestId) {
        finish(
          reject,
          new PricePredictionError('AI model returned a mismatched request identifier.'),
        );
        return;
      }
      if (
        typeof result.predictedPrice !== 'number' ||
        !Number.isFinite(result.predictedPrice) ||
        result.predictedPrice <= 0 ||
        typeof result.modelVersion !== 'string' ||
        !result.modelVersion
      ) {
        finish(reject, new PricePredictionError('AI model returned an invalid price.'));
        return;
      }
      console.info('Animal model inference completed:', {
        requestId: result.requestId || 'unspecified',
        animalType: input.animalType,
        breed: input.breed,
        age: input.ageYears ?? input.age,
        weight: input.weightKg ?? input.weight,
        location: input.location,
        modelVersion: result.modelVersion,
        predictedPrice: result.predictedPrice,
      });
      finish(resolve, result);
    });
    child.stdin.on('error', () => {
      finish(reject, new PricePredictionError('AI price prediction is unavailable.'));
    });
    child.stdin.end(JSON.stringify(input));
  });
}

export const predictAnimalPrice = createPricePredictor();
