import assert from 'node:assert/strict';
import { test } from 'node:test';
import { createPricePredictor } from '../src/price-prediction.js';

const predictionInput = {
  animalType: 'Cow',
  breed: 'Sahiwal',
  age: '4',
  weight: '370',
  location: 'Karachi',
  requestId: 'price-prediction-test',
};

test('forwards the prediction request to the configured Python service', async () => {
  let forwarded;
  const predictor = createPricePredictor({
    serviceUrl: 'http://127.0.0.1:8765/predict',
    fetchImpl: async (url, options) => {
      forwarded = {
        url,
        method: options.method,
        headers: options.headers,
        body: JSON.parse(options.body),
      };
      return Response.json({
        predictedPrice: 472538.58,
        modelVersion: 'livestock-price-rf-1a75c66',
        requestId: predictionInput.requestId,
      });
    },
  });

  const result = await predictor(predictionInput);

  assert.deepEqual(forwarded, {
    url: 'http://127.0.0.1:8765/predict',
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: predictionInput,
  });
  assert.equal(result.predictedPrice, 472538.58);
  assert.equal(result.requestId, predictionInput.requestId);
});

test('reports a Python service timeout distinctly', async () => {
  const predictor = createPricePredictor({
    timeoutMs: 10,
    fetchImpl: async (_url, { signal }) => new Promise((_resolve, reject) => {
      signal.addEventListener('abort', () => reject(signal.reason), { once: true });
    }),
  });

  await assert.rejects(
    predictor(predictionInput),
    (error) => error.code === 'MODEL_TIMEOUT' &&
      error.message === 'AI price prediction timed out.',
  );
});
